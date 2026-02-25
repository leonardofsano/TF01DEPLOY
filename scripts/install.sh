#!/usr/bin/env bash
# =============================================================================
# NexaTech Soluções Digitais — Script de Instalação e Deploy
# TF01 - Implementação de Software | UniFAAT 2026.1
#
# Uso:
#   chmod +x scripts/install.sh
#   ./scripts/install.sh
#
# Testado em: Ubuntu 20.04 LTS / Ubuntu 22.04 LTS
# =============================================================================

set -euo pipefail   # Aborta em caso de erro, variável não declarada ou pipe falho

# ---- Cores para output -------------------------------------------------------
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
BOLD='\033[1m'
NC='\033[0m'  # No Color

# ---- Variáveis de configuração -----------------------------------------------
SITE_NAME="nexatech"
SITE_DIR="/var/www/${SITE_NAME}"
NGINX_CONF_AVAILABLE="/etc/nginx/sites-available/${SITE_NAME}"
NGINX_CONF_ENABLED="/etc/nginx/sites-enabled/${SITE_NAME}"
NGINX_DEFAULT_ENABLED="/etc/nginx/sites-enabled/default"
LOG_DIR="/var/log/nginx"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "${SCRIPT_DIR}")"
WEBSITE_DIR="${PROJECT_DIR}/website"

# ---- Funções auxiliares -------------------------------------------------------
info()    { echo -e "${BLUE}[INFO]${NC}  $*"; }
success() { echo -e "${GREEN}[OK]${NC}    $*"; }
warn()    { echo -e "${YELLOW}[WARN]${NC}  $*"; }
error()   { echo -e "${RED}[ERRO]${NC}  $*" >&2; exit 1; }
step()    { echo -e "\n${BOLD}${BLUE}==> $*${NC}"; }

# ---- Verificações iniciais ---------------------------------------------------
check_root() {
    if [[ "${EUID}" -eq 0 ]]; then
        error "Não execute este script como root. Use um usuário com sudo."
    fi
}

check_sudo() {
    if ! sudo -n true 2>/dev/null; then
        info "Este script precisa de sudo para instalar pacotes e configurar o Nginx."
        sudo -v || error "Falha ao obter permissões sudo."
    fi
}

check_os() {
    if [[ ! -f /etc/os-release ]]; then
        error "Sistema operacional não suportado. Use Ubuntu 20.04+ ou Debian."
    fi
    # shellcheck disable=SC1091
    source /etc/os-release
    info "Sistema detectado: ${PRETTY_NAME}"
}

check_website_files() {
    if [[ ! -d "${WEBSITE_DIR}" ]]; then
        error "Diretório 'website/' não encontrado em: ${PROJECT_DIR}"
    fi
    if [[ ! -f "${WEBSITE_DIR}/index.html" ]]; then
        error "Arquivo 'website/index.html' não encontrado."
    fi
    success "Arquivos do site encontrados em: ${WEBSITE_DIR}"
}

# ---- 1. Atualizar repositório de pacotes ------------------------------------
update_packages() {
    step "Atualizando lista de pacotes..."
    sudo apt-get update -qq
    success "Lista de pacotes atualizada."
}

# ---- 2. Instalar Nginx -------------------------------------------------------
install_nginx() {
    step "Verificando instalação do Nginx..."

    if command -v nginx &>/dev/null; then
        NGINX_VERSION=$(nginx -v 2>&1 | grep -oP '[\d.]+')
        warn "Nginx já está instalado (versão ${NGINX_VERSION}). Pulando instalação."
    else
        info "Instalando Nginx..."
        sudo apt-get install -y nginx
        success "Nginx instalado com sucesso."
    fi
}

# ---- 3. Habilitar Nginx no boot ----------------------------------------------
enable_nginx_boot() {
    step "Habilitando Nginx para iniciar automaticamente no boot..."
    sudo systemctl enable nginx
    success "Nginx habilitado no boot (systemctl enable nginx)."
}

# ---- 4. Criar diretório do site e copiar arquivos ----------------------------
deploy_website() {
    step "Fazendo deploy dos arquivos do site..."

    # Criar diretório com permissões corretas
    sudo mkdir -p "${SITE_DIR}"

    # Copiar arquivos do site
    info "Copiando arquivos para ${SITE_DIR}..."
    sudo cp -r "${WEBSITE_DIR}/." "${SITE_DIR}/"

    # Definir proprietário como www-data
    sudo chown -R www-data:www-data "${SITE_DIR}"

    # Permissões: diretórios 755, arquivos 644
    sudo find "${SITE_DIR}" -type d -exec chmod 755 {} \;
    sudo find "${SITE_DIR}" -type f -exec chmod 644 {} \;

    success "Arquivos copiados e permissões configuradas:"
    info "  Proprietário: www-data:www-data"
    info "  Diretórios:   755 (rwxr-xr-x)"
    info "  Arquivos:     644 (rw-r--r--)"
}

# ---- 5. Configurar Virtual Host ----------------------------------------------
configure_virtualhost() {
    step "Configurando Virtual Host do Nginx..."

    # Copiar arquivo de configuração
    sudo cp "${PROJECT_DIR}/nginx/site.conf" "${NGINX_CONF_AVAILABLE}"
    sudo chmod 644 "${NGINX_CONF_AVAILABLE}"
    sudo chown root:root "${NGINX_CONF_AVAILABLE}"

    # Remover link simbólico do site default, se existir
    if [[ -L "${NGINX_DEFAULT_ENABLED}" ]]; then
        sudo rm -f "${NGINX_DEFAULT_ENABLED}"
        warn "Link simbólico do site 'default' removido."
    fi

    # Criar link simbólico para habilitar o site
    if [[ -L "${NGINX_CONF_ENABLED}" ]]; then
        warn "Link simbólico já existe em sites-enabled. Recriando..."
        sudo rm -f "${NGINX_CONF_ENABLED}"
    fi

    sudo ln -s "${NGINX_CONF_AVAILABLE}" "${NGINX_CONF_ENABLED}"
    success "Virtual host '${SITE_NAME}' habilitado."
}

# ---- 6. Criar diretórios de log personalizados --------------------------------
setup_logs() {
    step "Configurando diretórios e arquivos de log..."

    # Os arquivos de log são criados automaticamente pelo Nginx,
    # mas garantimos que o diretório existe e tem as permissões corretas.
    sudo mkdir -p "${LOG_DIR}"
    sudo chown root:adm "${LOG_DIR}"
    sudo chmod 755 "${LOG_DIR}"

    success "Diretório de logs configurado: ${LOG_DIR}"
    info "  Logs de acesso:  ${LOG_DIR}/nexatech_access.log"
    info "  Logs de erro:    ${LOG_DIR}/nexatech_error.log"
}

# ---- 7. Ocultar versão do Nginx (server_tokens) -------------------------------
configure_security() {
    step "Aplicando configuração de segurança no nginx.conf..."

    # Verifica se server_tokens já está desabilitado
    if sudo grep -q "server_tokens off" /etc/nginx/nginx.conf; then
        warn "'server_tokens off' já está configurado. Pulando."
    else
        # Insere 'server_tokens off;' dentro do bloco http
        sudo sed -i '/^\s*http\s*{/a\\tserver_tokens off;' /etc/nginx/nginx.conf
        success "'server_tokens off' adicionado ao nginx.conf (oculta versão do Nginx)."
    fi
}

# ---- 8. Testar e recarregar Nginx --------------------------------------------
reload_nginx() {
    step "Testando configuração do Nginx..."

    if sudo nginx -t; then
        success "Configuração do Nginx válida."
    else
        error "Erro na configuração do Nginx. Verifique os logs acima."
    fi

    step "Reiniciando Nginx..."
    sudo systemctl restart nginx

    # Verificar se o Nginx está rodando
    if sudo systemctl is-active --quiet nginx; then
        success "Nginx está rodando."
    else
        error "Nginx não iniciou. Execute: sudo systemctl status nginx"
    fi
}

# ---- 9. Verificação final -----------------------------------------------------
final_check() {
    step "Verificação final do deploy..."

    # Testa se o site responde na porta 80
    if command -v curl &>/dev/null; then
        HTTP_STATUS=$(curl -s -o /dev/null -w "%{http_code}" http://localhost/)
        if [[ "${HTTP_STATUS}" == "200" ]]; then
            success "Site respondendo com HTTP ${HTTP_STATUS} em http://localhost/"
        else
            warn "Site retornou HTTP ${HTTP_STATUS}. Verifique os logs do Nginx."
        fi

        # Testa a página 404
        HTTP_404=$(curl -s -o /dev/null -w "%{http_code}" http://localhost/pagina-inexistente-xyz)
        if [[ "${HTTP_404}" == "404" ]]; then
            success "Página 404 personalizada funcionando (HTTP ${HTTP_404})."
        else
            warn "Página 404 retornou HTTP ${HTTP_404}. Verifique a configuração."
        fi
    else
        warn "curl não instalado. Acesse manualmente: http://localhost/"
    fi
}

# ---- Resumo da instalação ----------------------------------------------------
print_summary() {
    echo ""
    echo -e "${BOLD}${GREEN}╔══════════════════════════════════════════════════════════════╗${NC}"
    echo -e "${BOLD}${GREEN}║         DEPLOY CONCLUÍDO COM SUCESSO — NexaTech              ║${NC}"
    echo -e "${BOLD}${GREEN}╚══════════════════════════════════════════════════════════════╝${NC}"
    echo ""
    echo -e "${BOLD}Acesso ao site:${NC}"
    echo -e "  🌐 http://localhost/"
    echo -e "  🌐 http://localhost/sobre.html"
    echo -e "  🌐 http://localhost/servicos.html"
    echo -e "  🌐 http://localhost/contato.html"
    echo ""
    echo -e "${BOLD}Arquivos do site:${NC}     ${SITE_DIR}"
    echo -e "${BOLD}Config do Nginx:${NC}      ${NGINX_CONF_AVAILABLE}"
    echo -e "${BOLD}Log de acesso:${NC}        ${LOG_DIR}/nexatech_access.log"
    echo -e "${BOLD}Log de erro:${NC}          ${LOG_DIR}/nexatech_error.log"
    echo ""
    echo -e "${BOLD}Comandos úteis:${NC}"
    echo -e "  sudo systemctl status nginx"
    echo -e "  sudo tail -f ${LOG_DIR}/nexatech_access.log"
    echo -e "  sudo tail -f ${LOG_DIR}/nexatech_error.log"
    echo -e "  sudo nginx -t"
    echo ""
}

# ---- Execução principal -------------------------------------------------------
main() {
    echo ""
    echo -e "${BOLD}${BLUE}NexaTech Soluções Digitais — Script de Instalação${NC}"
    echo -e "TF01 - Implementação de Software | UniFAAT 2026.1"
    echo "-----------------------------------------------------------"
    echo ""

    check_root
    check_sudo
    check_os
    check_website_files

    update_packages
    install_nginx
    enable_nginx_boot
    deploy_website
    configure_virtualhost
    setup_logs
    configure_security
    reload_nginx
    final_check
    print_summary
}

main "$@"
