# Processeur RISC-V 32 bits monocycle en VHDL

Implémentation en VHDL d'un processeur monocycle exécutant un sous-ensemble du jeu d'instructions **RV32I**.
Le projet est développé avec **Quartus Prime Lite 24.1std** (cible Cyclone V `5CGXFC7C7F23C8`) et simulé avec **Questa / ModelSim**.

## Sommaire

1. [État d'avancement](#état-davancement)
2. [Architecture](#architecture)
3. [Contrôleur](#contrôleur)
4. [Modules d'accès mémoire : LM et SM](#modules-daccès-mémoire--lm-et-sm)
5. [Arborescence du dépôt](#arborescence-du-dépôt)
6. [Programmes de test](#programmes-de-test)
7. [Simulation](#simulation)
8. [Points d'attention](#points-dattention)

---

## État d'avancement

| Famille | Instructions | État |
|---|---|---|
| R-type | ADD, SUB, SLL, SLT, SLTU, XOR, SRL, SRA, OR, AND | Implémenté |
| I-type arithmétique | ADDI, SLTI, SLTIU, XORI, ORI, ANDI, SLLI, SRLI, SRAI | Implémenté |
| Loads | LB, LH, LW, LBU, LHU | Implémenté, validé avec `load_03.hex` |
| Stores | SB, SH, SW | Implémenté, à valider |
| Branchements | BEQ, BNE, BLT, BGE, BLTU, BGEU | Intégré, à valider |
| Sauts et U-type | JAL, JALR, AUIPC | À faire |

---

## Architecture

![Chemin de données](docs/img/datapath.png)

*Chemin de données du processeur. Les éléments en rouge (ImmExt, BC, multiplexeur de l'opérande A, signaux `insType`, `Bsel`, `load`, `Btype`, `Bres`) sont les ajouts nécessaires aux branchements.*

### Parcours d'une instruction

1. **PC** : le registre PC fournit l'adresse de l'instruction.
2. **IMEM** : la mémoire d'instructions renvoie l'instruction (`inst`).
3. **Contrôleur** : il décode l'instruction et produit tous les signaux de commande.
4. **REG[]** : le banc de registres lit `rs1` (`inst[19:15]`) et `rs2` (`inst[24:20]`) ; il écrit `rd` (`inst[11:7]`) via `BusW`.
5. **ImmExt** : il extrait l'immédiat (types I, S ou B) selon `insType`.
6. **Opérandes de l'ALU** :
   - l'opérande A vaut `BusA`, ou le PC pour un branchement (`Bsel`) ;
   - l'opérande B vaut `BusB`, ou l'immédiat (`immSel`).
7. **ALU** : elle calcule le résultat, ou l'adresse mémoire (`rs1 + imm`), ou l'adresse cible d'un branchement (`PC + imm`).
8. **BC** : le comparateur de branchement compare `BusA` et `BusB` selon `funct3` (`Btype`) et renvoie `Bres`.
9. **DMEM, SM et LM** :
   - un store passe par **SM**, qui fabrique le mot à réécrire ;
   - un load passe par **LM**, qui extrait et étend l'octet ou le demi-mot lu.
10. **Écriture** : un multiplexeur choisit entre le résultat de l'ALU et la sortie de LM (`loadAcc`) pour écrire dans le banc de registres.
11. **PC suivant** : `PC + 4`, ou la sortie de l'ALU si un branchement est pris (`pcLoad`).

### Conventions

- **PC en octets** : il est incrémenté de 4. L'IMEM est adressée par mot avec `pc_out(9 downto 2)`.
- **DMEM adressée par mot** : l'adresse est `alu_res(9 downto 2)`. Les deux bits de poids faible, `alu_res(1 downto 0)`, servent à LM et SM pour choisir l'octet ou le demi-mot.
- **Fin de programme** : le PC s'arrête sur la première instruction vide (`00000000`), ou à la fin de la mémoire (199 mots).
- **Lecture de la DMEM** : elle doit être disponible dans le même cycle que l'adresse, car SM a besoin du mot courant (`q`) pour une lecture-modification-écriture.

---

## Contrôleur

Entrée : `instr` (32 bits) et `bRes` (résultat de BC).

| Sortie | Rôle |
|---|---|
| `aluOp` (4 bits) | opération de l'ALU |
| `we` | écriture dans le banc de registres |
| `immSel` | 1 : opérande B = immédiat, 0 : opérande B = `BusB` |
| `load` | 1 : écriture dans `rd` de la sortie de LM, 0 : de l'ALU (`loadAcc` du schéma) |
| `wrMem` | écriture dans la DMEM |
| `Bsel` | 1 : opérande A = PC, 0 : opérande A = `BusA` |
| `insType` (3 bits) | type d'immédiat pour ImmExt |
| `pcLoad` | 1 : le PC charge la sortie de l'ALU (branchement pris) |

### Valeurs par type d'instruction

| Instruction | `we` | `immSel` | `load` | `wrMem` | `Bsel` | `insType` | `pcLoad` |
|---|---|---|---|---|---|---|---|
| R-type | 1 | 0 | 0 | 0 | 0 | `000` | 0 |
| I-type | 1 | 1 | 0 | 0 | 0 | `000` | 0 |
| Load | 1 | 1 | 1 | 0 | 0 | `000` | 0 |
| Store | 0 | 1 | 0 | 1 | 0 | `001` | 0 |
| Branch | 0 | 1 | 0 | 0 | 1 | `010` | `bRes` |

### Encodage de `insType`

| `insType` | Immédiat |
|---|---|
| `000` | I |
| `001` | S |
| `010` | B |
| `011` | U (réservé) |
| `100` | J (réservé) |

### Encodage de `aluOp`

`aluOp = {bit30, funct3}` : le même encodage est utilisé par le contrôleur, l'ALU et le testbench.

| `aluOp` | Opération | `aluOp` | Opération |
|---|---|---|---|
| `0000` | ADD / ADDI | `0100` | XOR / XORI |
| `1000` | SUB | `0101` | SRL / SRLI |
| `0001` | SLL / SLLI | `1101` | SRA / SRAI |
| `0010` | SLT / SLTI | `0110` | OR / ORI |
| `0011` | SLTU / SLTIU | `0111` | AND / ANDI |

Les loads, les stores et les branchements utilisent `0000` (ADD) pour calculer l'adresse.

### Comparateur de branchement (BC)

| `bType` (funct3) | Instruction | `bRes = 1` si |
|---|---|---|
| `000` | BEQ | `BusA = BusB` |
| `001` | BNE | `BusA /= BusB` |
| `100` | BLT | `BusA < BusB` (signé) |
| `101` | BGE | `BusA >= BusB` (signé) |
| `110` | BLTU | `BusA < BusB` (non signé) |
| `111` | BGEU | `BusA >= BusB` (non signé) |

---

## Modules d'accès mémoire : LM et SM

La DMEM est adressée par mots de 32 bits. LM et SM permettent de lire et d'écrire des octets (`B`) et des demi-mots (`H`).

### LM (Load Module)

![Module LM](docs/img/lm.png)

LM aligne et étend la donnée lue :

1. `res[1]` choisit le demi-mot, puis `res[0]` choisit l'octet dans ce demi-mot.
2. `funct3[2]` sélectionne l'extension : 0 pour une extension de signe (`LB`, `LH`), 1 pour une extension par zéros (`LBU`, `LHU`).
3. `funct3[1:0]` sélectionne la sortie : `00` octet, `01` demi-mot, `10` mot.

Exemple avec le mot lu `8091A2B3` :

| Instruction | Décalage (`res`) | Résultat |
|---|---|---|
| `LB` | 0 | `FFFFFFB3` |
| `LB` | 1 | `FFFFFFA2` |
| `LBU` | 3 | `00000080` |
| `LH` | 2 | `FFFF8091` |
| `LHU` | 2 | `00008091` |
| `LW` | 0 | `8091A2B3` |

### SM (Store Module)

![Module SM](docs/img/sm.png)

Pour écrire un octet ou un demi-mot, il faut réécrire le mot entier en conservant les autres octets : c'est une lecture-modification-écriture.

- `data` est la valeur à écrire (`rs2`) ; `q` est le mot actuel de la DMEM.
- Le masque `m` (4 bits) décide, octet par octet : `m[i] = 0` prend un octet de `data`, `m[i] = 1` conserve celui de `q`.

| Instruction | Masque `m` | Octets modifiés |
|---|---|---|
| `SB`, `res = 00/01/10/11` | `E`/`D`/`B`/`7` | l'octet visé |
| `SH`, `res[1] = 0 / 1` | `C` / `3` | demi-mot bas / haut |
| `SW` | `0` | les 4 octets |

Exemple avec `data = AABBCCDD` et `q = 11223344` :

| Instruction | `res` | Mot écrit |
|---|---|---|
| `SB` | `00` | `112233DD` |
| `SB` | `01` | `1122DD44` |
| `SB` | `10` | `11DD3344` |
| `SB` | `11` | `DD223344` |
| `SH` | `00` | `1122CCDD` |
| `SH` | `10` | `CCDD3344` |
| `SW` | `00` | `AABBCCDD` |

---

## Arborescence du dépôt

```
.
├── README.md
├── adapt_repo.sh              # script utilitaire du dépôt
├── docs/
│   ├── assignement1_description.txt
│   ├── singlePortRam_description.txt
│   └── img/                   # schémas utilisés dans ce README
├── programs/                  # programmes de test (.hex, un mot de 32 bits par ligne)
├── quartus/                   # projets Quartus (.qpf / .qsf)
│   └── simulation/questa/     # fichiers générés par NativeLink
├── rtl/                       # sources VHDL
├── sim/                       # scripts ModelSim / Questa (.do)
└── tb/                        # testbenches (.vht)
```

### Sources VHDL (`rtl/`)

| Fichier | Entité | Rôle |
|---|---|---|
| `processeur.vhd` | `processeur` | niveau supérieur du CPU : instancie et relie tous les blocs |
| `alu.vhd` | `alu` | unité arithmétique et logique |
| `regBank.vhd` | `regbank` | banc de 32 registres de 32 bits |
| `controleur.vhd` | `controleur` | décodeur d'instructions |
| `immext.vhd` | `immext` | extension de l'immédiat (I, S, B) |
| `bc.vhd` | `bc` | comparateur de branchement |
| `lm.vhd` | `lm` | module de lecture (load) |
| `sm.vhd` | `sm` | module d'écriture (store) |
| `mux.vhd` | `mux` | multiplexeur de l'opérande A (PC / `BusA`) |
| `mux2.vhd` | `mux2` | multiplexeur de l'écriture dans `rd` (ALU / LM) |
| `pc.vhd` | `pc_register` | registre PC |
| `imem.vhd` | `imem` | mémoire d'instructions, initialisée par un fichier `.hex` |
| `dmem.vhd` | `dmem` | mémoire de données |
| `singlePortRam.vhd` | | RAM mono-port, voir `docs/singlePortRam_description.txt` |
| `compteur.vhd`, `TP1.vhd`, `assignement1.vhd` | | fichiers des travaux précédents |

### Testbenches (`tb/`)

`tb_processeur.vht` (CPU complet), `tb_alu.vht`, `tb_controleur.vht`, `registerBank.vht`, `Pc.vht`, `Imem.vht`, `Dmem.vht`, `Compteur.vht`.

---

## Programmes de test

Les programmes sont des fichiers `.hex` d'un mot de 32 bits par ligne, chargés dans l'IMEM via le générique `INIT_FILE`.

| Programme | Contenu | État |
|---|---|---|
| `add_01`, `add_02`, `add_03`, `sub_02` | ADD, SUB | À valider |
| `addi_01`, `ori_01`, `xori_01`, `slli_01` | instructions I-type | À valider |
| `and_02`, `or_02`, `xor_02`, `slt_02` | instructions logiques et comparaisons | À valider |
| `sll_sra_02`, `sll_srl_02` | décalages | À valider |
| `load_02` | `LW` aux adresses 0 et 8 | À valider |
| `load_03` | `LB`, `LH`, `LW`, `LBU`, `LHU` à tous les décalages | Validé |
| `store_01`, `store_02` | `SB`, `SH`, `SW` | À valider |
| `beq_02`, `bne_02`, `blt_02`, `bge_02`, `bltu_02`, `bgeu_02` | branchements | À valider |
| `auipc_01`, `jal_01`, `jalr_01` | AUIPC, JAL, JALR | Non supporté |

---

## Simulation

### Lancer la simulation

1. Ouvrir un projet Quartus (`quartus/*.qpf`) et compiler (*Processing → Start Analysis & Elaboration*).
2. Lancer *Tools → Run Simulation Tool → RTL Simulation*, ce qui ouvre Questa avec `tb_processeur` comme banc de test.
3. Pour n'afficher que les signaux utiles, exécuter dans la console de Questa :

```tcl
do wave.do
```

Le script `sim/wave.do` ajoute les signaux principaux : PC, instruction, signaux de contrôle (`imm_sel`, `load_sel`, `reg_we`, `wrMem`), chemin de données (`alu_res`, `dmem_out`, `wb_data`) et banc de registres.

### Choisir le programme exécuté

Le programme est défini dans `processeur.vhd`, dans l'instance `inst_rom`, par le générique `INIT_FILE`. Remplacer le chemin par celui du fichier de `programs/` à exécuter.

### Ce que fait `tb_processeur.vht`

| Étape | Contenu |
|---|---|
| 1 | Initialisation du banc de registres : `Ri = i` |
| 2 | Test unitaire de l'ALU et du banc de registres, avec modèle de référence, pour R-type, I-type et le calcul d'adresse des loads |
| 3 | Exécution du programme `.hex` sur le CPU complet pendant `PROG_CYCLES` cycles |

À la fin de l'étape 2, le transcript affiche :

```
Test unitaire termine : N tests, 0 erreur(s)
```

L'étape 3 n'a pas de vérification automatique : le résultat se contrôle dans la forme d'onde, en suivant `pc_out`, `instruction`, `alu_res`, `dmem_out` et `wb_data`, puis le contenu final du banc de registres.

---

## Points d'attention

- **Chemin de `INIT_FILE`** : il est actuellement absolu (`/home/.../codeMemoire/...`). Utiliser un chemin relatif vers `programs/` pour que le dépôt fonctionne sur une autre machine.
- **Fichiers générés** : `quartus/db/`, `quartus/incremental_db/`, `quartus/output_files/` et `quartus/simulation/questa/rtl_work/` sont régénérés par les outils. Les fichiers `*.bak` et `*.orig` sont des sauvegardes. Il vaut mieux les exclure du dépôt avec un `.gitignore` :

```gitignore
quartus/db/
quartus/incremental_db/
quartus/output_files/
quartus/simulation/questa/rtl_work/
quartus/simulation/questa/transcript
quartus/simulation/questa/msim_transcript
quartus/simulation/questa/*.wlf
quartus/simulation/questa/wlf*
quartus/simulation/questa/vsim_stacktrace.vstf
*.bak
*.bak1
*.orig
```

- **Instructions non supportées** : JAL, JALR et AUIPC ne sont pas encore gérées. Le contrôleur les traite comme des instructions inconnues (aucune écriture).
