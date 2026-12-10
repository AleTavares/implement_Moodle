# Evidências — Moodle
Data: 04/12/2026

## Container na EC2 (via SSM)
Nome: docker-moodle-1
Status: Up ~1h, porta 0.0.0.0:80->80/tcp
Imagem: docker-moodle (construída no boot da EC2)

## Moodle na EC2
Versão: 4.1.22+ (Build: 20251212)
PHP: 8.1.34
wwwroot: http://ec2-44-203-244-81.compute-1.amazonaws.com ✅
dbhost: moodle-challenge-db.co19khhgwqgm.us-east-1.rds.amazonaws.com ✅
dbtype: pgsql ✅
dataroot: /var/moodledata ✅
config.php sintaxe: No syntax errors detected ✅

## Conectividade
pg_isready → moodle-challenge-db...:5432: accepting connections ✅

## HTTP
GET http://ec2-44-203-244-81.compute-1.amazonaws.com → 200 OK ✅
GET .../login/index.php → 200 OK ✅
Sem redirecionamentos para DNS antigo ✅
Links internos apontam para DNS atual ✅

## Moodle Local
Container: docker-moodle-1, Up 28h, porta 8080:80
HTTP localhost:8080 → 200 OK ✅
Título: "Página inicial | MoodleLab" ✅
HTTP localhost:8080/login/index.php → 200 OK ✅

## Capturas de tela

### C1 — Moodle local com usuário logado (localhost:8080)
![Painel do Moodle local](../prints/C1-moodle-local-dashboard.png)

Painel (`/my/`) do site "MoodleLab" em `http://localhost:8080`, com o usuário
logado. Captura de 17/11/2026.

### C2 (parcial) — Moodle local com usuário logado em 08/12/2026
![Painel do Moodle local em dezembro](../prints/C2-moodle-local-painel-logado.png)

Painel (`/my/`) do "MoodleLab" em `http://localhost:8080`, com o mesmo usuário da
captura C1 (17/11/2026) ainda logado e o calendário em dezembro/2026. A captura mostra
que o login funcionou e que o usuário continua no banco três semanas depois. Ainda não
mostra o formulário de login pedido pelo C2.

### C2b — Página de login local respondendo (08/12/2026)
![Containers e HTTP da página de login](../prints/C2b-moodle-local-http-login.png)

`docker-moodle-1` e `docker-db-1` (healthy) em execução, e
`GET http://localhost:8080/login/index.php` → **HTTP 200** com o título
"Acesso ao site | MoodleLab".

### C1b — Instalador web do Moodle local
![Instalador do Moodle 4.1.22+](../prints/C1b-moodle-local-instalador.png)

Tela "Instalação → Linguagem" em `http://localhost:8080/install.php`. A aba do
navegador mostra a versão Moodle 4.1.22+.

### C5 — Página inicial do Moodle na EC2
![Moodle na EC2](../prints/C5-moodle-ec2-homepage.png)

Página inicial do site "Moodle Challenge AWS" em
`http://ec2-44-203-244-81.compute-1.amazonaws.com` (DNS da implantação atual).

### C7 — Painel administrativo do Moodle na EC2
![Painel do administrador na EC2](../prints/C7-moodle-ec2-admin.png)

Administrador logado no painel (`/my/`), com o menu "Site administration" visível.
Observação: esta captura é de uma implantação anterior, no DNS
`ec2-44-211-57-122.compute-1.amazonaws.com` (novembro/2026). A EC2 foi recriada
depois disso e o DNS atual é `ec2-44-203-244-81`.
