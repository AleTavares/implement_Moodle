# Incidente de Segurança — Chave SSH Exposta

**Data da auditoria:** 06/12/2026\
**Região consultada:** `us-east-1`\
**Classificação:** PARCIALMENTE MITIGADO. A exposição na conta atualmente consultada está reduzida, mas a revogação e a rotação da chave não foram verificadas.\
**Risco residual:** INDETERMINADO\
**Situação do incidente:** ABERTO. Rotação e revogação pendentes.

## 1. Resumo do incidente

Segundo o registro original deste incidente, uma chave privada SSH RSA foi compartilhada em uma conversa anterior e deve ser considerada **comprometida**. Esta auditoria não teve acesso a essa conversa e não leu nenhum arquivo de chave privada. A origem da exposição, portanto, não foi reverificada.

O Key Pair usado pelo projeto é `vockey`, apresentado no projeto como o Key Pair fornecido pelo AWS Academy Learner Lab (`docs/architecture-design.md`). A API da AWS não informa quem criou o Key Pair, então essa origem não pôde ser confirmada pela consulta.

## 2. Impacto potencial

- **Severidade potencial:** alta.
- **Recurso associado:** instância EC2 `i-0c15a02ded4d32455` (região `us-east-1`), registrada no estado local do Terraform com `key_name = "vockey"` e associada à conta `********7041`.
- **Acesso possível com a chave exposta:** SSH como `ec2-user`, se a instância original continuar existindo e aceitando conexões. Isso não foi verificado.
- **Riscos:** acesso não autorizado à instância, alteração de dados do Moodle, leitura de credenciais armazenadas na instância e descumprimento do requisito R14.11 do projeto.

## 3. Evidências verificadas

Todas as consultas foram de leitura. Saídas registradas, com valores sensíveis mascarados, em:

- `docs/evidencias/auditoria-aws-identity-2026-12-06.txt`
- `docs/evidencias/auditoria-key-pairs-2026-12-06.txt`
- `docs/evidencias/auditoria-recursos-aws-2026-12-06.txt`

Fatos comprovados por essas consultas:

- A conta autenticada é `********8531`, na role `voclabs`, região `us-east-1`.
- O Key Pair `vockey` (RSA) existe na conta autenticada, com data de criação 02/12/2026 informada pela AWS.
- Na conta autenticada e na região `us-east-1`, a consulta de instâncias EC2 retornou 0 reservas, a de instâncias RDS retornou 0 e a de Security Groups com nome `moodle-*` retornou 0.
- A única VPC encontrada é a padrão (`172.31.0.0/16`).

## 4. Identidade AWS consultada

| Campo | Valor (mascarado) |
|-------|-------------------|
| Conta | `********8531` |
| ARN | `arn:aws:sts::********8531:assumed-role/voclabs/user****` |
| Região | `us-east-1` |
| Tipo | sessão temporária (assumed-role) |

## 5. Diferenças entre o estado Terraform e a AWS

O estado local (`terraform/terraform.tfstate`, workspace `default`, backend local) lista 23 entradas (21 recursos gerenciados e 2 data sources). Os ARNs desses recursos indicam a conta `********7041`, diferente da conta autenticada (`********8531`).

| Recurso no estado | ID registrado | Encontrado na conta autenticada |
|-------------------|---------------|----------------------------------|
| EC2 | `i-0c15a02ded4d32455` | Não (0 instâncias na região) |
| RDS | `moodle-aws-db` | Não (0 instâncias na região) |
| VPC | `vpc-0105602a01e42163d` (`10.0.0.0/16`) | Não (só existe a VPC padrão `172.31.0.0/16`) |
| Security Groups `moodle-*` | n/d | Não (0 encontrados) |
| Key Pair `vockey` | n/d | Sim |

**Conclusão:** a infraestrutura registrada no estado Terraform não foi localizada na conta AWS atualmente autenticada. Como a conta original registrada no estado é diferente, não foi possível confirmar se os recursos foram destruídos, encerrados ou permanecem em outra conta.

Não foi consultada nenhuma região além de `us-east-1`. Não foi executado `terraform plan`, `refresh`, `apply`, `destroy` nem `import`.

## 6. Situação da chave `vockey`

| Item | Situação |
|------|----------|
| Chave privada exposta anteriormente | Registrado no incidente original; não reverificado |
| Origem Learner Lab | Informada na documentação do projeto; não confirmável pela API |
| Rotação | **Não confirmada** |
| Revogação | **Não confirmada** |
| Logs SSH da instância original | **Não acessíveis** |
| Situação da instância original | **Não verificável** |
| Key Pair `vockey` na conta atual | Existe (RSA, criado em 02/12/2026) |

Não foi feita comparação entre a chave exposta e o Key Pair `vockey` da conta atual. Isso exigiria acesso à chave privada, que esta auditoria não leu. Sem essa comparação, não é possível dizer se são a mesma chave. Também não é possível dizer que a ausência de EC2 na conta atual elimina o risco: a instância original pode existir em outra conta.

## 7. Ações efetivamente realizadas

- Busca por arquivos `*.pem`, `*.key` e `*vockey*` no projeto. Nenhum arquivo de chave privada encontrado. Foram encontrados apenas `08-instance-profile-vockey.txt` e `08-key-pair-vockey.png`.
- Busca por `vockey` nos arquivos `.tf`. A chave aparece como valor padrão em `terraform/variables.tf` e em `terraform/modules/compute/variables.tf`. Não existe configuração alternativa de chave.
- Consultas AWS somente leitura (seção 3) e leitura do estado Terraform (`state list` e `state show`).
- Verificação Git. Nenhum arquivo de chave privada está rastreado. `ec2-key-pair.png`, `ebs-gp3-service-quota.png`, `moodle-local.png` e `16-terraform-estatica.txt` estão no `.gitignore`.
- **`08-key-pair-vockey.png` está rastreada e foi incluída no commit local `2fa88bf`.** A imagem foi aprovada com ressalva (mostra o nome do Key Pair e o tipo RSA). Nenhum branch remoto conhecido localmente contém esse commit (`git branch -r --contains 2fa88bf` não retornou resultado). Isso não foi checado diretamente no GitHub.

## 8. Ações não realizadas

- Rotação ou substituição da chave `vockey`.
- Exclusão ou reimportação de Key Pair.
- Acesso à instância original e revisão de logs SSH.
- Consulta à conta `********7041` e a outras regiões.
- Comparação da chave exposta com o Key Pair da conta atual.
- Qualquer alteração em recursos AWS ou no estado Terraform.

## 9. Limitações do AWS Academy Learner Lab

- A conta autenticada nesta sessão (`********8531`) não é a conta do estado Terraform (`********7041`). A causa da diferença não foi apurada.
- Não há acesso aos logs nem à instância da conta original.
- Hipótese não comprovada: o Learner Lab pode usar contas diferentes entre sessões, o que explicaria a divergência.
- Não foi testado se o Learner Lab permite excluir ou substituir o Key Pair `vockey`.

## 10. Recomendações de mitigação

As etapas abaixo são recomendações. Nenhuma foi executada. Dependem de autorização e, para as que envolvem a instância original, de acesso à conta onde ela estiver.

### 10.1 Revisar logs de acesso (prioritário, se a instância original for localizada)

```bash
ssh -i <chave_privada> ec2-user@<EC2_DNS>
sudo journalctl -u sshd --since "2026-12-01" | grep "Accepted publickey"
last -n 50
who
```

Objetivo: identificar acessos não autorizados com a chave exposta.

### 10.2 Gerar e importar um novo par de chaves

```bash
ssh-keygen -t rsa -b 4096 -f ~/.ssh/moodle-new -C "moodle-aws-new-key"

aws ec2 import-key-pair \
  --key-name moodle-new \
  --public-key-material fileb://~/.ssh/moodle-new.pub \
  --region us-east-1
```

### 10.3 Atualizar o Terraform para usar a nova chave

Alterar o valor padrão de `key_name` em `terraform/variables.tf` e em `terraform/modules/compute/variables.tf` (hoje `"vockey"`). Trocar `key_name` recria a instância EC2 (novo DNS público, perda de dados não persistidos, nova configuração de `wwwroot` no Moodle). Revisar com `terraform plan` antes de qualquer `apply`.

### 10.4 Revogar a chave exposta

Depois de validar a nova chave, remover o Key Pair antigo da conta onde a instância original estiver e remover a chave pública antiga de `~/.ssh/authorized_keys` das instâncias que ainda existirem. Não foi verificado se o Learner Lab permite a exclusão de `vockey`.

### 10.5 Alternativa menos disruptiva

Se a instância original for localizada e não puder ser recriada, adicionar uma chave nova em `~/.ssh/authorized_keys`, testar o acesso por um segundo terminal e só depois remover a chave exposta. Isso não atualiza o Terraform nem o Key Pair da AWS.

### 10.6 Prevenção

1. Nunca compartilhar chaves privadas em chat, e-mail ou repositório.
2. Guardar credenciais em um gerenciador de segredos.
3. Rotacionar chaves SSH regularmente.
4. Manter chaves privadas fora do repositório (`*.pem` e `*.key` no `.gitignore`).

## 11. Status final

**PARCIALMENTE MITIGADO. Rotação e revogação pendentes. Risco residual indeterminado.**

O incidente não está resolvido. Os itens abaixo continuam sem comprovação:

- rotação da chave;
- revogação da chave;
- situação da instância original;
- ausência de acessos não autorizados.

## Atualização de 07/12/2026: reimplantação com chave nova

- Uma chave SSH nova (ed25519) foi gerada localmente e importada na conta `********8531` como Key Pair `moodle-new`. A chave privada não foi lida nem copiada para o repositório.
- A reimplantação de 07/12/2026 usou essa chave (`key_name = "moodle-new"` no `terraform.tfvars` local) e foi destruída no mesmo dia com `terraform destroy`. Ver `docs/evidencias/reimplantacao-aws-2026-12-07.txt`.
- A `vockey` **não foi revogada**: continua existindo na conta `********8531`. O valor padrão de `key_name` no código também continua `"vockey"`.
- A situação da instância original, na conta `********7041`, **continua não verificável**.

A classificação não muda: PARCIALMENTE MITIGADO, risco residual INDETERMINADO. A troca de chave vale para a infraestrutura nova; a revogação da chave exposta e a verificação da conta original seguem pendentes.

## Referências

- [AWS: Amazon EC2 key pairs](https://docs.aws.amazon.com/AWSEC2/latest/UserGuide/ec2-key-pairs.html)
- Requisito R14.11 do projeto: proteção de chaves privadas
