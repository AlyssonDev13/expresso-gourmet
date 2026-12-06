-- Campanha de Natal administrável pelo painel (migração aditiva).
--
-- Cria uma única função. Não altera tabelas, colunas, políticas de segurança,
-- produtos, preços, categorias nem pedidos.
-- A campanha é gravada em expresso_public_catalog.payload->'campaigns', campo que
-- as rotinas atuais de atualização do catálogo já preservam.
--
-- Para desfazer: drop function public.admin_update_campaign(jsonb);

create or replace function public.admin_update_campaign(p_campaign jsonb)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $function$
declare
  c_imagem constant text := '^(https://[^[:space:]"''<>]+|/?[A-Za-z0-9._/-]*)$';
  c_data constant text := '^([0-9]{4}-[0-9]{2}-[0-9]{2})?$';
  v_id text;
  v_menu jsonb;
  v_list jsonb;
  v_inicio text;
  v_fim text;
begin
  if not coalesce(public.is_active_staff(), false)
     or coalesce(public.current_app_role(), '') <> 'owner' then
    raise exception 'Apenas a proprietária pode alterar a campanha.' using errcode = '42501';
  end if;

  if p_campaign is null or jsonb_typeof(p_campaign) <> 'object'
     or octet_length(p_campaign::text) > 20000 then
    raise exception 'Campanha inválida.' using errcode = '22023';
  end if;

  v_id := coalesce(p_campaign->>'id', '');
  if v_id !~ '^[a-z0-9-]{1,40}$' or coalesce(p_campaign->>'type', '') <> 'natal' then
    raise exception 'Identificação da campanha inválida.' using errcode = '22023';
  end if;

  if coalesce(jsonb_typeof(p_campaign->'enabled'), '') <> 'boolean' then
    raise exception 'Informe se a campanha está ativada.' using errcode = '22023';
  end if;

  if char_length(btrim(coalesce(p_campaign->>'title', ''))) not between 1 and 120
     or char_length(coalesce(p_campaign->>'text', '')) > 300 then
    raise exception 'Confira o título e o texto da campanha.' using errcode = '22023';
  end if;

  if coalesce(p_campaign->>'heroImage', '') !~ c_imagem then
    raise exception 'Endereço da foto principal inválido.' using errcode = '22023';
  end if;

  v_inicio := coalesce(p_campaign->>'startsAt', '');
  v_fim := coalesce(p_campaign->>'endsAt', '');
  if v_inicio !~ c_data or v_fim !~ c_data then
    raise exception 'Período de exibição inválido.' using errcode = '22023';
  end if;
  -- o cast também recusa datas inexistentes, como 2026-02-30
  if nullif(v_fim, '')::date < nullif(v_inicio, '')::date then
    raise exception 'A data final precisa ser igual ou posterior à inicial.' using errcode = '22023';
  end if;

  if coalesce(jsonb_typeof(p_campaign->'menus'), '') <> 'array' then
    raise exception 'Informe os menus da campanha.' using errcode = '22023';
  end if;
  if jsonb_array_length(p_campaign->'menus') not between 1 and 6 then
    raise exception 'A campanha precisa ter de 1 a 6 menus.' using errcode = '22023';
  end if;

  for v_menu in select value from jsonb_array_elements(p_campaign->'menus') loop
    if jsonb_typeof(v_menu) <> 'object'
       or coalesce(v_menu->>'id', '') !~ '^[a-z0-9-]{1,40}$'
       or coalesce(jsonb_typeof(v_menu->'enabled'), '') <> 'boolean'
       or coalesce(jsonb_typeof(v_menu->'people'), '') <> 'number'
       or coalesce(jsonb_typeof(v_menu->'price'), '') <> 'number'
       or coalesce(jsonb_typeof(v_menu->'items'), '') <> 'array'
       or char_length(coalesce(v_menu->>'label', '')) > 60
       or coalesce(v_menu->>'image', '') !~ c_imagem
       or coalesce(v_menu->>'detailImage', '') !~ c_imagem then
      raise exception 'Dados de um dos menus são inválidos.' using errcode = '22023';
    end if;
    if (v_menu->>'people')::numeric not between 1 and 1000
       or (v_menu->>'people')::numeric <> trunc((v_menu->>'people')::numeric)
       or (v_menu->>'price')::numeric not between 0 and 100000 then
      raise exception 'Confira o número de pessoas e o preço dos menus.' using errcode = '22023';
    end if;
    if jsonb_array_length(v_menu->'items') not between 1 and 30
       or exists (
         select 1 from jsonb_array_elements(v_menu->'items') as item(value)
         where jsonb_typeof(item.value) <> 'string'
            or char_length(btrim(item.value #>> '{}')) not between 1 and 120
       ) then
      raise exception 'Confira a composição dos menus.' using errcode = '22023';
    end if;
  end loop;

  -- trava a linha para não competir com a atualização automática do catálogo
  select coalesce(payload->'campaigns', '[]'::jsonb)
    into v_list
    from public.expresso_public_catalog
   where id = true
     for update;

  if not found then
    raise exception 'Catálogo público não encontrado.' using errcode = 'P0002';
  end if;

  if jsonb_typeof(v_list) <> 'array' then
    v_list := '[]'::jsonb;
  end if;

  select coalesce(jsonb_agg(t.item order by t.ord), '[]'::jsonb)
    into v_list
    from jsonb_array_elements(v_list) with ordinality as t(item, ord)
   where t.item->>'id' is distinct from v_id;

  update public.expresso_public_catalog
     set payload = jsonb_set(coalesce(payload, '{}'::jsonb), '{campaigns}', v_list || jsonb_build_array(p_campaign), true),
         updated_at = now()
   where id = true;

  return p_campaign;
end;
$function$;

revoke all on function public.admin_update_campaign(jsonb) from public, anon;
grant execute on function public.admin_update_campaign(jsonb) to authenticated;
