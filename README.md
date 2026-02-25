# TF01 - NexaTech Soluções Digitais

## Aluno
- **Nome:** Leonardo Ferreira Sano
- **RA:** 6324073
- **Curso:** Análise e Desenvolvimento de Sistemas
- **Disciplina:** Implementação de Software
- **Professor:** Alexandre Tavares
- **Instituição:** UniFAAT

---

## Empresa Fictícia
- **Nome:** NexaTech Soluções Digitais
- **Ramo:** Tecnologia da Informação e Desenvolvimento de Software
- **Descrição:** Empresa especializada em desenvolvimento de soluções digitais sob medida, automação de processos e consultoria em TI para pequenas e médias empresas.

---

## Como Executar

### Pré-requisitos
- Ubuntu 20.04 / 22.04 / 24.04 LTS
- Acesso sudo
- Git instalado

### Instalação

```bash
# Clone o repositório
git clone https://github.com/leonardofsano/TF01DEPLOY.git
cd TF01DEPLOY

# Dê permissão de execução ao script
chmod +x scripts/install.sh

# Execute o script de instalação
./scripts/install.sh
```

### Acesso
- **Site principal:** http://localhost
- **Páginas disponíveis:**
  - `/` → Home
  - `/sobre.html` → Sobre a Empresa
  - `/servicos.html` → Serviços
  - `/contato.html` → Contato
  - Qualquer URL inválida → Página 404 personalizada

---

## Configurações Aplicadas

- Nginx configurado com virtual host personalizado em `/etc/nginx/sites-available/nexatech`
- Logs personalizados em `/var/log/nginx/nexatech_access.log` e `/var/log/nginx/nexatech_error.log`
- Permissões configuradas: arquivos `644`, diretórios `755`, proprietário `www-data`
- Página 404 customizada configurada no virtual host
- Nginx habilitado para iniciar automaticamente no boot via `systemctl enable nginx`

---

## Comandos Úteis

```bash
# Verificar status do Nginx
sudo systemctl status nginx

# Reiniciar o Nginx
sudo systemctl restart nginx

# Testar configuração do Nginx
sudo nginx -t

# Ver logs de acesso
sudo tail -f /var/log/nginx/nexatech_access.log

# Ver logs de erro
sudo tail -f /var/log/nginx/nexatech_error.log

# Ver logs padrão de acesso
sudo tail -f /var/log/nginx/access.log

# Ver logs padrão de erro
sudo tail -f /var/log/nginx/error.log
```

---

## Estrutura do Projeto

```
TF01/
├── README.md                    ← Este arquivo
├── website/
│   ├── index.html               ← Página principal
│   ├── sobre.html               ← Sobre a Empresa
│   ├── servicos.html            ← Serviços oferecidos
│   ├── contato.html             ← Formulário de contato
│   ├── 404.html                 ← Página de erro personalizada
│   ├── css/
│   │   └── style.css            ← Estilos CSS personalizados
│   └── images/
│       └── logo.svg             ← Logo da empresa
├── nginx/
│   └── site.conf                ← Configuração do virtual host
├── scripts/
│   └── install.sh               ← Script de instalação automatizada
└── docs/
    ├── empresa.md               ← Documentação da empresa fictícia
    └── configuracao.md          ← Documentação técnica
```

---

## Segurança

- Permissões mínimas necessárias nos arquivos do site
- Nginx rodando como usuário `www-data` (sem root)
- Headers de segurança configurados no virtual host
- Logs separados por aplicação para facilitar auditoria

---

*TF01 - Implementação de Software | UniFAAT 2026.1*
