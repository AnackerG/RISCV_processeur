# Processeur RISC-V (VHDL)

Implémentation en VHDL d'un processeur RISC-V (jeu d'instructions RV32I),
réalisée dans le cadre du cours CDSP à Télécom. Conçu avec Intel Quartus
Prime Lite 24.1std, simulé avec Questa/ModelSim, cible FPGA Cyclone V.

## Architecture

| Module            | Fichier                  | Rôle                                      |
|-------------------|--------------------------|-------------------------------------------|
| Processeur (top)  | `rtl/processeur.vhd`     | Assemblage de tous les blocs              |
| Contrôleur        | `rtl/controleur.vhd`     | Décodage des instructions, signaux de commande |
| ALU               | `rtl/alu.vhd`            | Unité arithmétique et logique             |
| Banc de registres | `rtl/regBank.vhd`        | Registres x0–x31                          |
| Compteur de programme | `rtl/pc.vhd`         | Registre PC                               |
| Compteur          | `rtl/compteur.vhd`       | Compteur                                  |
| Mémoire d'instructions | `rtl/imem.vhd`      | ROM de programme                          |
| Mémoire RAM       | `rtl/singlePortRam.vhd`  | RAM single port (données)                 |

## Structure du dépôt

```
.
├── rtl/        Sources VHDL
├── tb/         Testbenches (.vht)
├── sim/        Scripts de simulation Questa/ModelSim (.do)
├── programs/   Programmes de test au format .hex
├── quartus/    Fichiers de projet Quartus (.qpf, .qsf)
└── docs/       Descriptions et documentation
```

## Programmes de test

Le dossier `programs/` contient un programme `.hex` par instruction
ou groupe d'instructions testé : `add`, `addi`, `and`, `or`, `xor`, `ori`,
`xori`, `sub`, `slt`, `slli`, `sll/srl/sra`, `auipc`, `beq`, `bne`, `blt`,
`bge`, `bltu`, `bgeu`, `jal`, `jalr`, `load`, `store`.

## Utilisation

### Simulation
1. Ouvrir Questa/ModelSim.
2. Compiler les fichiers de `rtl/` puis ceux de `tb/`.
3. Lancer par exemple `tb_processeur` après avoir chargé un fichier de
   `programs/` dans la mémoire d'instructions (ou utiliser les scripts `sim/*.do`).

### Synthèse
1. Ouvrir `quartus/assignement1.qpf` (ou `singlePortRam.qpf`) dans Quartus.
2. Vérifier que les chemins des fichiers sources dans le `.qsf` pointent
   vers `../rtl/` (les fichiers ont été déplacés depuis le dossier du projet).
3. Compiler puis programmer la carte.

## Auteur

Gui — Télécom, CDSP
