# Diária — gestão de equipe

Site responsivo para cadastrar funcionários e suas chaves Pix, lançar presenças e adiantamentos e calcular o fechamento semanal. O pagamento é feito pelo banco do responsável; o site permite copiar a chave Pix e registrar manualmente que a transferência foi concluída.

## Configuração do Supabase

1. Crie um projeto no [Supabase](https://supabase.com/).
2. No painel do projeto, abra **SQL Editor**, cole o conteúdo de `supabase.sql` e execute. O script cria as tabelas, a função de gravação e as políticas RLS.
3. Na página **Authentication > URL Configuration**, configure a URL do site publicado como URL permitida de redirecionamento.
4. Abra `index.html` em um navegador servido por HTTPS (por exemplo, GitHub Pages ou um servidor local). Informe a **Project URL** e a chave **anon/public** ou **publishable** do projeto na tela inicial.
5. Crie uma conta com seu e-mail e senha. Se a confirmação de e-mail estiver habilitada no Supabase, confirme o endereço antes de entrar.

O site guarda a configuração pública do projeto neste navegador. Cada conta autenticada só consegue ler e alterar os próprios dados por meio das políticas de segurança em nível de linha (RLS). Nunca informe a chave `service_role` no site nem a publique.

## Uso semanal

- Cadastre cada funcionário, a diária padrão e o tipo/chave Pix.
- Lance uma presença para cada dia trabalhado. O valor pode ser ajustado no lançamento.
- Registre adiantamentos na data em que ocorreram; só é permitido para uma pessoa com presença nessa data.
- Em **Pagamentos**, escolha uma data da semana. O sistema calcula as diárias menos os adiantamentos, permite copiar a chave Pix e registra a data/valor quando você marca o pagamento como feito.

Marcar como pago é apenas um registro: não inicia nem confirma uma transferência bancária. Confira os dados do destinatário e faça o Pix no aplicativo do seu banco.

## Desenvolvimento local

Como o login do Supabase usa redirecionamento e a API do navegador, sirva a pasta por HTTP em vez de abrir o HTML como `file://`. Por exemplo, com Python instalado:

```powershell
python -m http.server 8000
```

Depois abra `http://localhost:8000` e inclua essa URL nas URLs permitidas do Supabase durante o desenvolvimento.
