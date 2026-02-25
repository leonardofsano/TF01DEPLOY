# Documentação Técnica — Configuração do Servidor Web

> TF01 - Implementação de Software | UniFAAT 2026.1  
> Aluno: Leonardo Ferreira Sano  
> Empresa fictícia: NexaTech Soluções Digitais

---

## 1. Visão Geral

Este documento descreve todos os passos realizados para configurar o servidor web **Nginx** no ambiente Linux (Ubuntu 20.04+), incluindo instalação, deploy do site, configuração de virtual host, segurança e gerenciamento de permissões.

---

## 2. Ambiente de Execução

| Item                  | Detalhe                          |
|-----------------------|----------------------------------|
| **SO**                | Ubuntu 20.04 LTS / 22.04 LTS     |
| **Servidor Web**      | Nginx (versão testada: 1.18+)    |
| **Usuário de serviço** | `www-data`                      |
| **Diretório do site** | `/var/www/nexatech`              |
| **Config Nginx**      | `/etc/nginx/sites-available/nexatech` |
| **Porta**             | 80 (HTTP)                        |

---

## 3. Instalação do Nginx

### 3.1 Comandos executados

```bash
# Atualizar lista de pacotes
sudo apt-get update

# Instalar o Nginx
sudo apt-get install -y nginx

# Verificar versão instalada
nginx -v
# nginx version: nginx/1.18.0 (Ubuntu)

# Verificar status do serviço
sudo systemctl status nginx
```

### 3.2 Habilitar inicialização automática no boot

```bash
sudo systemctl enable nginx
# Resultado: Created symlink /etc/systemd/system/multi-user.target.wants/nginx.service
```

**Justificativa:** O comando `systemctl enable` cria um link simbólico no diretório `systemd`, garantindo que o Nginx seja iniciado automaticamente sempre que o sistema operacional for reiniciado, sem necessidade de intervenção manual.

---

## 4. Estrutura de Diretórios Criada

```
/var/www/nexatech/          ← Raiz do site (DOCUMENT ROOT)
├── index.html
├── sobre.html
├── servicos.html
├── contato.html
├── 404.html
├── css/
│   └── style.css
└── images/
    └── logo.svg

/etc/nginx/
├── nginx.conf              ← Configuração global (server_tokens off)
├── sites-available/
│   └── nexatech            ← Arquivo de configuração do virtual host
└── sites-enabled/
    └── nexatech -> /etc/nginx/sites-available/nexatech  (link simbólico)

/var/log/nginx/
├── nexatech_access.log     ← Log de acessos ao site NexaTech
└── nexatech_error.log      ← Log de erros do site NexaTech
```

---

## 5. Configuração do Virtual Host

### 5.1 Arquivo: `/etc/nginx/sites-available/nexatech`

O arquivo `nginx/site.conf` deste repositório foi copiado para o local acima. As principais diretivas configuradas são:

| Diretiva          | Valor / Descrição                                          |
|-------------------|------------------------------------------------------------|
| `listen`          | `80` — porta HTTP padrão                                  |
| `server_name`     | `localhost nexatech.local`                                 |
| `root`            | `/var/www/nexatech` — diretório dos arquivos do site       |
| `index`           | `index.html`                                               |
| `access_log`      | `/var/log/nginx/nexatech_access.log combined`             |
| `error_log`       | `/var/log/nginx/nexatech_error.log warn`                  |
| `error_page 404`  | `/404.html` — página de erro personalizada                |
| `autoindex`       | `off` — desabilita listagem de diretórios                  |

### 5.2 Habilitação do site

```bash
# Criar link simbólico para habilitar o virtual host
sudo ln -s /etc/nginx/sites-available/nexatech /etc/nginx/sites-enabled/

# Remover o virtual host default (evita conflito)
sudo rm /etc/nginx/sites-enabled/default

# Testar a configuração
sudo nginx -t
# nginx: the configuration file /etc/nginx/nginx.conf syntax is ok
# nginx: configuration file /etc/nginx/nginx.conf test is successful

# Recarregar o Nginx
sudo systemctl reload nginx
```

---

## 6. Configuração de Permissões

### 6.1 Princípio aplicado

Foi seguido o **princípio do menor privilégio**: cada arquivo e diretório recebe apenas as permissões estritamente necessárias para seu funcionamento.

### 6.2 Comandos executados

```bash
# Copiar arquivos do site para o diretório de produção
sudo cp -r website/. /var/www/nexatech/

# Definir proprietário como www-data (usuário do Nginx)
sudo chown -R www-data:www-data /var/www/nexatech

# Permissão 755 para diretórios: rwxr-xr-x
# - Dono (www-data): leitura, escrita e execução
# - Grupo/Outros: leitura e execução (navegar no diretório)
sudo find /var/www/nexatech -type d -exec chmod 755 {} \;

# Permissão 644 para arquivos: rw-r--r--
# - Dono (www-data): leitura e escrita
# - Grupo/Outros: apenas leitura
sudo find /var/www/nexatech -type f -exec chmod 644 {} \;
```

### 6.3 Tabela de permissões

| Tipo       | Permissão | Octal | Significado                               |
|------------|-----------|-------|-------------------------------------------|
| Diretório  | `rwxr-xr-x` | `755` | Dono: total; Grupo/Outros: ler e acessar |
| Arquivo    | `rw-r--r--` | `644` | Dono: ler/escrever; Grupo/Outros: ler    |
| Proprietário | `www-data:www-data` | — | Usuário do processo Nginx              |

### 6.4 Por que não usar 777?

Usar `chmod 777` concederia permissão de **escrita** a qualquer usuário do sistema, o que representa um risco grave de segurança: um atacante que obtivesse acesso ao servidor poderia modificar ou substituir os arquivos do site. As permissões `755`/`644` garantem que apenas o proprietário (`www-data`) possa escrever.

---

## 7. Configurações de Segurança Aplicadas

### 7.1 Headers HTTP de segurança

Configurados no virtual host (`nginx/site.conf`):

```nginx
add_header X-Frame-Options           "SAMEORIGIN"   always;
add_header X-Content-Type-Options    "nosniff"      always;
add_header X-XSS-Protection          "1; mode=block" always;
add_header Referrer-Policy           "strict-origin-when-cross-origin" always;
add_header Permissions-Policy        "geolocation=(), microphone=(), camera=()" always;
add_header Strict-Transport-Security "max-age=31536000; includeSubDomains" always;
```

| Header                      | Proteção                                                              |
|-----------------------------|-----------------------------------------------------------------------|
| `X-Frame-Options`           | Previne ataques de *clickjacking* via iframes de outros domínios     |
| `X-Content-Type-Options`    | Impede que o browser "adivinhe" o tipo MIME de respostas             |
| `X-XSS-Protection`          | Ativa filtro de XSS nativo do browser (legado, mas ainda útil)       |
| `Referrer-Policy`           | Controla quais informações de referência são enviadas nas requisições |
| `Permissions-Policy`        | Desabilita acesso a recursos sensíveis do dispositivo                |
| `Strict-Transport-Security` | Força HTTPS em futuras conexões (HSTS)                               |

### 7.2 Ocultar versão do Nginx

```nginx
# Em /etc/nginx/nginx.conf, dentro do bloco http:
server_tokens off;
```

**Justificativa:** Expor a versão do Nginx facilita ataques direcionados a vulnerabilidades conhecidas daquela versão específica.

### 7.3 Bloquear acesso a arquivos sensíveis

```nginx
# Bloqueia .htaccess, .git, .env, etc.
location ~ /\. {
    deny all;
}

# Bloqueia extensões de backup e configuração
location ~* \.(bak|conf|sh|sql|log)$ {
    deny all;
    return 404;
}
```

### 7.4 Desabilitar listagem de diretórios

```nginx
autoindex off;
```

**Justificativa:** Sem essa diretiva, o Nginx poderia listar todos os arquivos de um diretório que não tem `index.html`, expondo a estrutura interna do site.

### 7.5 Limitar tamanho de requisição

```nginx
client_max_body_size 2M;
```

**Justificativa:** Previne ataques de *denial of service* por upload de arquivos grandes.

---

## 8. Logs Personalizados

### 8.1 Configuração

```nginx
access_log /var/log/nginx/nexatech_access.log combined;
error_log  /var/log/nginx/nexatech_error.log warn;
```

### 8.2 Exemplos de entradas no log de acesso (formato `combined`)

```
127.0.0.1 - - [25/Feb/2026:14:32:01 -0300] "GET / HTTP/1.1" 200 8432 "-" "Mozilla/5.0..."
127.0.0.1 - - [25/Feb/2026:14:32:02 -0300] "GET /css/style.css HTTP/1.1" 200 15892 "http://localhost/" "Mozilla/5.0..."
127.0.0.1 - - [25/Feb/2026:14:32:10 -0300] "GET /pagina-inexistente HTTP/1.1" 404 1200 "-" "Mozilla/5.0..."
```

### 8.3 Visualizar logs em tempo real

```bash
# Log de acessos
sudo tail -f /var/log/nginx/nexatech_access.log

# Log de erros
sudo tail -f /var/log/nginx/nexatech_error.log

# Filtrar apenas erros 404
sudo grep " 404 " /var/log/nginx/nexatech_access.log
```

---

## 9. Página 404 Personalizada

A página `/var/www/nexatech/404.html` foi criada com design consistente ao restante do site, incluindo:

- Mensagem clara e amigável ao usuário
- Links de navegação para as principais páginas do site
- Informações de contato para reporte de erros
- Layout responsivo

A página é exibida automaticamente pelo Nginx para qualquer URL inexistente, graças à diretiva:

```nginx
error_page 404 /404.html;
location = /404.html {
    internal;
}
```

---

## 10. Verificação do Funcionamento

### 10.1 Checklist pós-deploy

```bash
# 1. Verificar status do Nginx
sudo systemctl status nginx

# 2. Testar configuração do Nginx
sudo nginx -t

# 3. Verificar se o site responde
curl -I http://localhost/
# Esperado: HTTP/1.1 200 OK

# 4. Verificar página 404
curl -I http://localhost/pagina-que-nao-existe
# Esperado: HTTP/1.1 404 Not Found

# 5. Verificar headers de segurança
curl -I http://localhost/ | grep -E "X-Frame|X-Content|X-XSS|Referrer"

# 6. Verificar permissões dos arquivos
ls -la /var/www/nexatech/

# 7. Verificar se Nginx está habilitado no boot
sudo systemctl is-enabled nginx
# Esperado: enabled
```

### 10.2 Páginas verificadas

| URL                               | Status esperado | Resultado |
|-----------------------------------|-----------------|-----------|
| `http://localhost/`               | 200 OK          | ✅        |
| `http://localhost/sobre.html`     | 200 OK          | ✅        |
| `http://localhost/servicos.html`  | 200 OK          | ✅        |
| `http://localhost/contato.html`   | 200 OK          | ✅        |
| `http://localhost/inexistente`    | 404 (custom)    | ✅        |

---

## 11. Solução de Problemas

| Sintoma                              | Possível causa                  | Solução                                          |
|--------------------------------------|---------------------------------|--------------------------------------------------|
| Nginx não inicia                     | Erro de sintaxe no `.conf`      | `sudo nginx -t` para identificar o erro          |
| "Permission denied" nos logs         | Permissões incorretas no site   | `sudo chown -R www-data:www-data /var/www/nexatech` |
| Site não carrega CSS                 | Caminho relativo incorreto no HTML | Verifique `href="css/style.css"` nos arquivos HTML |
| Porta 80 em uso                      | Apache ou outro processo        | `sudo lsof -i :80` para identificar o processo  |
| 404 não mostra página customizada    | Diretiva `internal` ausente     | Verificar configuração `error_page` no `.conf`   |

---

## 12. Referências

- [Nginx Documentation](https://nginx.org/en/docs/)
- [Ubuntu Server Guide — Nginx](https://ubuntu.com/server/docs/web-servers-nginx)
- [OWASP Secure Headers Project](https://owasp.org/www-project-secure-headers/)
- [Mozilla Web Security Guidelines](https://infosec.mozilla.org/guidelines/web_security)
- [Linux File Permissions — chmod](https://man7.org/linux/man-pages/man1/chmod.1.html)

---

*Documento gerado para fins acadêmicos — TF01 | UniFAAT 2026.1*
