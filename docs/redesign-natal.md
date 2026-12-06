# Redesign e campanha de Natal 2026

## O que muda

- `index.html`, `presentation/index.html` e `public/presentation/index.html`: novo desenho. As três cópias são idênticas.
- `assets/fonts/`: Cormorant Garamond e Manrope servidas pelo próprio site (licença OFL junto).
- `assets/brand/`: logotipos (SVG e PNG), ícones e imagem de compartilhamento.
- `robots.txt`, `sitemap.xml` e os dados do negócio publicados pela página (nome, endereço, telefone, Instagram).
- `public/icon.svg` e `public/manifest.webmanifest`: símbolo e cores novos. O manifest continua sem ligação com a página, como antes.
- `supabase/migrations/20261205000000_campaign_admin.sql`: função para editar a campanha pelo painel.

Produtos, preços, categorias, pedidos, login, painel e políticas de segurança continuam os mesmos.

## Antes de publicar

1. Publicar primeiro como **preview** na Vercel e abrir `/assets/brand/logo/expresso-gourmet-horizontal.svg`.
   Se der 404, o projeto está servindo só a pasta `public/` e precisa ser ajustado antes de ir para produção.
   A Vercel faz isso com o preset "Other" quando a pasta `public/` existe
   (https://vercel.com/docs/builds/configure-a-build). Neste repositório a página, `assets/`, `robots.txt`
   e `sitemap.xml` ficam na raiz.
2. Colocar as fotos (ver abaixo). Sem elas aparecem quadros com o símbolo da marca.
3. Aplicar a migração `20261205000000_campaign_admin.sql`. Sem ela a campanha aparece normalmente,
   mas o botão "Salvar campanha" do painel avisa que a função não existe.
   Para desfazer: `drop function public.admin_update_campaign(jsonb);`
4. Conferir o cardápio do banco com o PDF.
5. Rodar `node scripts/verify-live-app.mjs`.

## Buscadores

Depois de publicar, testar o endereço no Teste de Pesquisa Aprimorada do Google e enviar o `sitemap.xml`
pelo Google Search Console. Horário, CEP e faixa de preço ficaram de fora até a loja confirmar.

## Fotos

Cada espaço procura um arquivo `.webp` em `assets/<pasta>/<nome>.webp`. Basta colocar o arquivo com o nome da lista de fotos.
Produto com `image_url` preenchida no banco usa a foto do banco.
O nome do arquivo de um produto vem de `categoria-nome` sem acentos; se o produto for renomeado, o arquivo precisa acompanhar.

Já estão no projeto as cinco fotos de Natal (capa, menu para 10, menu para 20, sobremesa de morango e mesa posta),
geradas no Gemini. São ilustrativas, e o site avisa isso. **Antes de publicar, a loja precisa confirmar o que aparece nelas**:
amêndoas e passas no arroz, raspas e farelo sobre a sobremesa, bacon e passas na farofa, batata palha e as frutas em volta do peru.
Além delas, os outros 122 espaços do cardápio e da casa também têm foto, geradas no Gemini (ilustrativas); não sobra nenhum espaço vazio. A maioria tem entre 1000 e 1650 px; a mesa da seção "Uma experiência de sabor" (1306 px de largura) e as faixas de categoria (cerca de 1650 px) estão abaixo do ideal de 2400 px: se a loja quiser, basta substituir o arquivo com o mesmo nome. **Confirmar com a loja o que aparece em cada uma** (a lista está em `conferir-fotos.md`, na pasta da entrega).
Dez dessas imagens são genéricas e devem ser trocadas por foto real assim que a loja puder: a cozinha e o balcão (ilustrações, não são o espaço da UNINTA), as seis bebidas (Coca-Cola lata e PET, Delrio, Grapette, Guaraná e Nescau, geradas de propósito sem marca nem rótulo; os sabores de Delrio e Grapette são suposição) e os dois pães americanos (palpite: torta fria de pão de forma com recheio de frango; a loja precisa confirmar como é o prato).

Cada foto pode ter ao lado uma versão leve de 640 px de largura, com o mesmo nome e `-640` antes do `.webp`
(`ceia-natal-hero.webp` e `ceia-natal-hero-640.webp`). O site escolhe sozinho: o celular baixa a leve, o computador a principal.
Se a versão leve não existir, o site usa a principal, então colocar só a principal à mão também funciona.

## Pedido pelo WhatsApp (sem página de cadastro)

A página Pedido (nome, WhatsApp, pagamento e "Registrar pedido e gerar código") foi retirada da navegação. A sacola tem um
único botão, "Pedir pelo WhatsApp", que abre o WhatsApp da loja com a mensagem já escrita:

- nome do cliente (campo "Seu nome" na própria sacola, opcional);
- cada item com quantidade, valor unitário e valor da linha;
- total estimado.

Consequências: o pedido **não é gravado** no banco nem aparece na fila da equipe, e o preço da mensagem vem do cardápio
carregado na página, sem a conferência do servidor. A loja confirma valor e retirada pelo WhatsApp. O cliente ainda precisa
tocar em "enviar" dentro do WhatsApp; a página não manda mensagem sozinha. A sacola continua cheia depois de pedir, para o
caso de o WhatsApp não abrir.

O código do registro (`pickup-order`, página `view-checkout`) continua no arquivo, sem acesso: o endereço `#pedido` volta à
página inicial e a página está marcada como oculta. Para religar, basta devolver `'#pedido':'checkout'` à tabela de rotas em
`EG_VISTAS`, tirar o `hidden` da seção e trocar o botão da sacola.

Todos os botões de WhatsApp e Instagram são links comuns (`https://wa.me/...` e o perfil do Instagram), sem `window.open`,
porque visualizadores e navegadores embutidos bloqueiam janelas abertas por script. Em computador sem o aplicativo, o WhatsApp
abre a versão web. O número vem de Equipe > Configurações, ou de `EG_WA` no código se o banco não informar.

O original guardava o endereço do Supabase numa variável chamada `URL`, o que apagava o `URL` nativo do navegador. Visualizadores
e bibliotecas usam `new URL()` ao tratar cliques em links e falhavam com "URL is not a constructor", então os botões não abriam
nada. A variável agora se chama `SB_URL`; o comportamento é o mesmo.

Outras mensagens já prontas: ceias (nome do menu, valor e itens), travessas e sobremesas (nome e valor, quando há) e eventos
(nome, tipo, data, convidados e detalhes).

## Campanha

Sem registro no banco, vale a campanha escrita no código: de 01/11/2026 a 25/12/2026, ceias de R$ 850,00 (10 pessoas)
e R$ 1.240,00 (20 pessoas). Passada a data final, a página inicial volta sozinha à apresentação da casa.
Depois da migração, a proprietária edita tudo em Equipe > Campanha de Natal.

Os preços das travessas e a lista de sobremesas sob encomenda estão escritos no código (`EG_TRAVESSAS`, `EG_DOCES`),
não no banco.

## Publicação na Vercel

O `vercel.json` copia só os arquivos do site (`index.html`, `assets/`, `public/`, `robots.txt`, `sitemap.xml`, `apresentacao.html`) para `dist/` e publica essa pasta. Sem isso, a Vercel serve apenas `public/` quando ela existe e a página inicial dá 404. Também evita publicar `supabase/`, `docs/` e `scripts/`. Para testar localmente: rode o `buildCommand` do `vercel.json` e abra `dist/index.html`.

## Cardápio embutido (quando o servidor não responde)

O `index.html` leva a lista de preços da lanchonete (`EG_CATALOGO_LOCAL`, 81 produtos). O site tenta primeiro o catálogo do Supabase; se o servidor não responde, o cardápio embutido assume, os pedidos seguem pelo WhatsApp e nada fica salvo no banco. Se o Supabase voltar a responder com catálogo, o site passa a usar o do servidor sozinho.

Em 06/12/2026 o endereço do banco usado por este site (`lmiyjmbedygqeyuzyznm.supabase.co`) deixou de existir (o DNS responde "domínio inexistente"), e o cardápio aparecia como "Catálogo indisponível". Para usar o banco de novo, é preciso um projeto do Supabase com as migrações de `supabase/` aplicadas, trocar `SB_URL` e `KEY` no `index.html` e publicar o catálogo.

Nomes que se repetem em categorias diferentes (Normal, Com queijo, Com frango...) aparecem com a categoria na frente ("Tapioca com queijo"), para o pedido no WhatsApp não ficar ambíguo.
