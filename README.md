# BoardEmpire

Projeto Roblox estruturado com [Rojo](https://rojo.space/) e [Rokit](https://github.com/rojo-rbx/rokit).

## Estrutura

- `src/server` → `ServerScriptService`
- `src/client` → `StarterPlayer.StarterPlayerScripts`
- `src/shared` → `ReplicatedStorage`
- `default.project.json` → mapeamento entre arquivos e serviços Roblox
- `rokit.toml` → versão fixada do Rojo

## Começar

1. Instale o [Rokit](https://github.com/rojo-rbx/rokit) se ainda não estiver instalado.
2. Na raiz do projeto, execute `rokit install` para instalar a versão de Rojo definida em `rokit.toml`.
3. Execute `rojo plugin install` uma vez para instalar o plugin no Roblox Studio.
4. Abra o projeto no Studio e execute `rojo serve` nesta pasta. Conecte o plugin do Rojo ao servidor local.

Para gerar um arquivo de lugar, execute `rojo build -o build/BoardEmpire.rbxl`.
