# Lanceur pour Windows (PowerShell).  Usage : .\kmod.ps1 <commande> [arguments]
param([string]$Cmd = "help", [Parameter(ValueFromRemainingArguments = $true)][string[]]$Rest = @())
$ErrorActionPreference = "Stop"
Set-Location $PSScriptRoot

$Image  = "kmod-lab"
$Volume = "kmod-lab-kernel"

function Ensure-Image {
  docker image inspect $Image *> $null
  if ($LASTEXITCODE -ne 0) { docker build -t $Image . }
}

function DRun([string[]]$CmdArgs) {
  $KmodDir = if ($env:KMOD_DIR) { $env:KMOD_DIR } else { "modules" }
  docker run --rm -it -v "${PWD}:/work" -v "${Volume}:/kernel" -e "KMOD_DIR=$KmodDir" $Image @CmdArgs
}

switch ($Cmd) {
  "setup" { docker build -t $Image .; DRun (@("bash", "scripts/build-kernel.sh")) }
  "run"   { Ensure-Image; DRun (@("bash", "scripts/run.sh") + $Rest) }
  "test"  { Ensure-Image; DRun (@("bash", "scripts/run.sh", "--test") + $Rest) }
  "new"   { Ensure-Image; DRun (@("bash", "scripts/new-module.sh") + $Rest) }
  "shell" { Ensure-Image; DRun (@("bash", "scripts/run.sh") + $Rest) }
  "container" { Ensure-Image; DRun (@("bash")) }
  "clear-all" {
    $patterns = @("*.o", "*.ko", "*.mod", "*.mod.c", "*.cmd", "Module.symvers", "modules.order")
    Get-ChildItem -Path modules, solutions -Recurse -Force -File -ErrorAction SilentlyContinue -Include $patterns | Remove-Item -Force -Verbose
    Get-ChildItem -Path modules, solutions -Recurse -Force -Directory -ErrorAction SilentlyContinue -Filter .tmp_versions | Remove-Item -Recurse -Force
    Write-Host ">> Dossier nettoye : il ne reste que les sources"
  }
  "clean" { docker rmi $Image 2>$null; docker volume rm $Volume 2>$null }
  default {
@"
Commandes :
  setup              construit l'image Docker et compile le noyau (une fois, ~5-15 min)
  run  [module...]   compile les modules et ouvre un shell dans la VM de test
  test [module...]   compile, charge puis décharge chaque module automatiquement
  new  <nom>         cree modules\<nom>.c (module minimal) a ajouter dans obj-m
  shell [module...]  demarre la VM de test et ouvre un shell root dedans
                     (insmod, rmmod, lsmod, mknod... ; modules dans /modules)
  container          shell dans le conteneur Docker (make, outils...)
  clean              supprime l'image et le noyau compile
  clear-all          supprime les fichiers de compilation des modules (dossier pret a zipper)

Pour tester le corrige : $env:KMOD_DIR="solutions"; .\kmod.ps1 shell
"@
  }
}
