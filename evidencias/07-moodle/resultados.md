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
