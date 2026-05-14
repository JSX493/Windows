# Custom Debian/Ubuntu ISO para VirtualBox com aparência Windows

## Objetivo
Criar uma ISO customizada baseada em Debian/Ubuntu Minimal que:
- usa XFCE com tema e barra de tarefas Windows-like
- instala Google Chrome como navegador padrão
- adiciona Nala e suporte Flatpak/winget-like
- inclui VirtualBox Guest Additions para tela cheia e pastas compartilhadas
- gera uma ISO bootável pronta para uso em VirtualBox

## Arquivos gerados
- `build-custom-debian-iso.sh` - script de automação usando `live-build`
- `autoinstall-ubuntu-minimal.yaml` - exemplo de autoinstall para instalação automática

## Requisitos do host
Instale no host Debian/Ubuntu:
- `live-build`
- `debootstrap`
- `squashfs-tools`
- `xorriso`
- `isolinux`
- `syslinux-common`
- `git`, `wget`, `curl`, `ca-certificates`, `gnupg2`

## Como usar o script
1. Copie este diretório para um host Debian/Ubuntu com internet.
2. Torne o script executável:
   ```bash
   sudo chmod +x build-custom-debian-iso.sh
   ```
3. Execute o script como root:
   ```bash
   sudo ./build-custom-debian-iso.sh bookworm
   ```
4. A ISO será gerada no diretório pai como `custom-windows-like-bookworm-amd64.iso`.

## Como usar Cubic (opcional)
1. Instale Cubic:
   ```bash
   sudo apt install cubic
   ```
2. Abra o Ubuntu/Debian Minimal ISO no Cubic.
3. No terminal do Cubic, instale:
   ```bash
   sudo apt update
   sudo apt install xfce4 xfce4-goodies lightdm google-chrome-stable nala flatpak \
     virtualbox-guest-utils virtualbox-guest-x11 virtualbox-guest-dkms \
     papirus-icon-theme breeze-gtk breeze-icon-theme arc-theme
   ```
4. Copie scripts de configuração e temas para `/etc/skel` e `/etc/profile.d`.
5. Feche o projeto no Cubic para gerar a nova ISO.

## Autoinstall
O arquivo `autoinstall-ubuntu-minimal.yaml` é um exemplo para instalações automatizadas em Ubuntu com suporte a autoinstall.

### Como adicionar o autoinstall à ISO
1. Monte ou extraia a ISO original.
2. Copie `autoinstall-ubuntu-minimal.yaml` para a raiz do sistema de arquivos da ISO.
3. Ajuste o `user-data` e a senha conforme necessário.
4. Garanta que o arquivo `boot/grub/grub.cfg` ou `isolinux/txt.cfg` aponta para `autoinstall`.

## Como gerar um ISO bootável a partir de um diretório
Se você já tiver um diretório com o sistema de arquivos preparado, use:

```bash
sudo xorriso -as mkisofs \
  -r -J -joliet-long -l \
  -isohybrid-mbr /usr/lib/ISOLINUX/isohdpfx.bin \
  -b isolinux/isolinux.bin \
  -c isolinux/boot.cat \
  -no-emul-boot \
  -boot-load-size 4 \
  -boot-info-table \
  -o custom-windows-like.iso \
  /path/para/diretorio
sudo isohybrid --uefi custom-windows-like.iso || true
```

## Customizações recomendadas
- Use `XFCE` em vez de KDE para desempenho em máquinas virtuais.
- Adicione temas e ícones Windows como `Papirus` + `Breeze`.
- Configure o painel XFCE com um menu de estilo Windows e atalhos para `Thunar`.
- Para maior compatibilidade, use Debian Bookworm ou Ubuntu 24.04 LTS.

## Observações
- O script do `live-build` gera um ISO híbrido pronto para VirtualBox.
- O `winget` Linux criado é um wrapper simples para `flatpak`.
- Se quiser Microsoft Edge em vez de Chrome, altere o pacote no hook para instalar o `.deb` do Edge.
