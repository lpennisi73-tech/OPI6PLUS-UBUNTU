# Série Sky1 portée sur Linux 7.4 (BOOKWORM)

Copie de `patches/sky1-7.3.5` portée sur **Linux 7.4** (noyau « 7.4.0 ») le 2026-12-21.
Utilisée par `config/kernels/7.4-stable.conf`. S'applique en mode strict (`git apply`, sans
fuzz) sur un `linux-7.4` vierge (53/53, avec `0052` et `0053`).

## Portage 7.3.5 → 7.4

Référence : `port-7.3.5` (7.3.5 + série 7.3.5, tags `apres-NNNN`) ; port : `port-7.4`.
1er tri : 37 OK, 4 FUZZ (0010, 0011, 0016, 0017 : lignes identiques, contexte rafraîchi), les
autres en REJ (0043 en cascade). Comparaison des deux arbres : 414 fichiers touchés, 326 non
modifiés en amont et identiques à la référence (sauf `arm_scmi/shmem.c`, une ligne vide).

| Patch | Conflit (amont 7.4) | Résolution |
|---|---|---|
| 0003 clk, 0004 reset, 0005 mailbox, 0007 pinctrl, 0008 PCIe, 0014 son (`cix-ipbloq.c`) | Remplacement général de `devm_kzalloc()` par `devm_kzalloc_obj()` / `_objs()` / `_flex()` | Fichiers constructeur entiers, comme en 7.3.5 (l'amont n'y a changé que cette écriture). |
| 0006 SCMI | L'amont passe à `fwnode`, ajoute un transport ACPI (PCC) et crée lui-même les périphériques standard | Réécrit sur la base amont. `common.h`, `optee.c`, `smc.c` et `virtio.c` ne sont plus modifiés. `bus.c` : la règle amont « perf seulement avec `#power-domain-cells` » ne vaut qu'en devicetree. `driver.c` : protocoles énumérés en ACPI pour `CIXHA006` seulement. `mailbox.c`, `shmem.c` : ACPI constructeur. Le chemin devicetree (celui qui sert) est celui de l'amont ; **le chemin ACPI n'est pas testé**. |
| 0018 divers | `ARM_SMMU_OPT_OVR_INSTCFG_DATA` prend le **bit 5**, déjà utilisé par `ARM_SMMU_OPT_PCIE_ATS_OVERRIDE` du constructeur (option active dans notre DT) ; dma350, gpio-cadence, hym8563 et pwm_bl retouchés | Option du constructeur déplacée au bit 7 : sans cela, le fuzz donnait deux options sur le même bit, sans erreur de compilation. Le reste : fusion, protections amont gardées. |
| 0019 rpmsg | Tampons rx et tx séparés (`rx_bufs`, `tx_bufs`, `num_rx_buf`, `rx_buf_size`, `last_tx_buf`) | Renommages dans les ajouts du constructeur. |
| 0042 son | `hdmi-codec` gère l'ELD vide | Les deux traitements gardés (`-ENODEV` → 0 et ELD vide). |
| 0049 (BOOKWORM) | panthor : fonctions d'IRQ générées par macro remplacées par `panthor_irq_suspend()` / `panthor_irq_resume()` | Deux appels renommés. L'amont vide maintenant les caches **après** avoir détaché l'espace d'adresses, sous le même verrou `as.slots_lock` que 0049 : relu, pas d'interblocage. |
| 0052 (BOOKWORM, nouveau) | Compilation des dossiers touchés : API DRM et pmdomain changées | linlon-dp : `.reset` (CRTC, plans) → `.atomic_create_state`, comme komeda (le cœur DRM détruit l'ancien état et remet le vblank à zéro lui-même) ; `<drm/drm_fb_helper.h>` supprimé en amont et inutilisé ; `drm_simple_encoder_init()` → `drm_encoder_init()` ; `genpd_power_on()` reçoit le périphérique (`__genpd_dev_pm_attach_acpi()`). |
| 0011 panthor (BOOKWORM, 2026-12-23) | Défaut présent dans toutes nos séries depuis la 7.2 : `gpu_write()` prend l'adresse des registres et non plus `ptdev` (sans avertissement du compilateur, `void *`). `panthor_gpu_l2_power_on()` écrivait donc dans la mémoire du noyau à chaque allumage du L2 | 14 appels corrigés (`ptdev->gpu->iomem`) ; registres PBHA et SYSC_ALLOC enfin programmés, relus sur la carte. Explique la valeur `0xffffffff00000001` de deux paniques et des Oops au démarrage. |
| 0053 (BOOKWORM, 2026-12-22) | Plus aucune température SCMI : `scmi-hwmon` 7.4 abandonne un capteur dont l'activation (`SENSOR_CONFIG_SET`) échoue, sauf avec `-EOPNOTSUPP` ; le firmware CIX répond `-ENOENT` pour tous | `-ENOENT` traité comme `-EOPNOTSUPP` : le capteur est gardé tel que le firmware l'a réglé (comportement de 7.3.5). |

Contrôles (2026-12-21, avant `0053`) : `check-strict` 52/52 identique à l'arbre de portage ; arbre préparé par
`bookworm-sky1-build.sh --kernel 7.4-stable --skip-build` (extras 9001-9009, 5 fixes, options
REQUIRED/FORCE OK) ; tous les dossiers de `.c` touchés + les 4 DTB compilent ; DTB de l'Orange Pi 6
Plus identique à 7.3.5. Compilé, démarré puis validé ensuite (noyau 7.4-3, 2026-12-30).

---

> Les séries 7.2, 7.3.1 et 7.3.5 décrites ci-dessous ont été retirées du dépôt (défaut de `0011`) ; elles
> restent dans l'historique git.

# Historique : série 7.3.5 (portage 7.3.1 → 7.3.5, BOOKWORM)

Copie de `patches/sky1-7.3.1` (51 patches) portée sur **Linux 7.3.5** le 2026-11-19.
Utilisée par `config/kernels/7.3.5-stable.conf`. S'applique en mode strict (`git apply`, sans
fuzz) sur un `linux-7.3.5` vierge (51/51).

## Portage 7.3.1 → 7.3.5

Référence : `port-7.3.1` (7.3.1 + série 7.3.1, tags `apres-NNNN`) ; port : `port-7.3.5`.
Les mises à jour stables 7.3.2 à 7.3.5 touchent 10 fichiers de la série. 1er tri : 48 OK,
2 FUZZ, 1 REJ. Lignes +/- de chaque patch identiques à la référence sauf l'adaptation ci-dessous ;
audit d'emplacement (`anchors.py`) sans écart.

| Patch | Conflit (amont 7.3.5) | Résolution |
|---|---|---|
| 0008 PCIe | « PCI: cadence: Remove device links to PHY » (le cœur PHY crée déjà ces liens depuis 2019) : champ `link` retiré de `struct cdns_pcie` et `device_link_add()` retiré de `pcie-cadence.c` | `pcie-cadence.h` constructeur sans le champ `link` (ni sa ligne de doc), comme l'amont ; `pcie-cadence.c` amont gardé. `pcie-cadence-plat.c` (aussi retouché en amont) n'est pas compilé (`PCIE_CADENCE_PLAT` coupé). |
| 0014 son | Fuzz : nouveaux correctifs `alc269.c` (Lenovo, ASUS, Acer…) | Contexte rafraîchi, lignes identiques. |
| 0018 divers | Fuzz : option `ARM_SMMU_OPT_FULL_CONT_RANGE_INV` ajoutée à `arm-smmu-v3.h` | Contexte rafraîchi, lignes identiques. |

Les autres échecs vus en `git apply` direct (0022, 0035, 0038, 0043, 0045) étaient en cascade.

---

# Historique : série 7.3.1 (portage 7.2 → 7.3.1, BOOKWORM)

Copie de `patches/sky1-7.2` (49 patches) portée sur **Linux 7.3.1** le 2026-10-30, + le patch
BOOKWORM `0050` (adaptation aux API 7.3) et, depuis le 2026-11-12, `0051` (fréquence annoncée du son HDMI/DP). Utilisée par `config/kernels/7.3.1-stable.conf`.
S'applique en mode strict (`git apply`, sans fuzz) sur un `linux-7.3.1` vierge (51/51).
Les patches portés portent la ligne `[ported to Linux 7.3.1 …]` ou `[rebased on Linux 7.3.1 …]`.

## Portage 7.2 → 7.3.1

Référence : `port-7.2.11` (7.2.11 + série 7.2, tags `apres-NNNN`) ; port : `port-7.3.1`.
1er tri : 34 OK, 6 FUZZ, 9 REJ (dont 3 en cascade). Tous les fichiers non touchés par l'amont
sont identiques à la référence ; pour les 67 fichiers modifiés en amont, lignes +/- identiques
à la référence sauf les adaptations ci-dessous.

| Patch | Conflit (amont 7.3) | Résolution |
|---|---|---|
| 0001 DT | `sky1.dtsi` : nœuds `fch_dmac` et `audss_cru` (compatible `cix,sky1-audss-cru`) ajoutés en amont, déjà définis autrement dans le DT constructeur | `sky1.dtsi` constructeur entier (celui de la série 7.2). Les en-têtes dt-bindings amont restent (inutilisés). Les 4 DTB `cix` compilent. |
| 0003 clk | `clk-sky1-audss.c` entré en amont (autre conception : `cix,sky1-audss-cru`, reset en bus auxiliaire), `drivers/clk/cix/` et `source …/cix/Kconfig` déjà présents | Pilote, Kconfig et Makefile constructeur (validés sur la carte) ; lignes amont de `drivers/clk/Kconfig`/`Makefile` gardées sans doublon (`obj-y += cix/`). |
| 0004 reset | `reset-sky1-audss.c` amont (auxiliaire) et `RESET_SKY1_AUDSS` déjà déclaré | Pilote constructeur (`cix,sky1-audss-reset`) ; entrée Kconfig/Makefile amont retirée, celle du constructeur gardée (une seule). |
| 0005 mailbox | Amont : `dev_err_probe()` dans la sonde | Sonde constructeur (même fichier que la série 7.2). |
| 0008 PCIe | Amont : debugfs Cadence (`PCIE_CADENCE_DEBUGFS`, états LTSSM, `is_hpa`, `cdns_pcie_hpa_host_disable()`) dans le cœur Cadence et `pci-sky1.c` | Fichiers Cadence de la série 7.2 (le constructeur retire l'infra HPA et a son propre `pci-sky1-debugfs`) ; les 2 appels debugfs amont retirés de `pcie-cadence-ep.c`. Tout `drivers/pci` compile (sky1, EP, j721e, sg2042). |
| 0010 USB | Amont : faute de frappe `cdn3,` corrigée dans `cdns3-plat.c` | Hunk réappliqué sur le texte amont. |
| 0013 réseau | Fuzz : `.acpi_match_table` placé hors de `.driver` (`macb_main.c`, ne compilerait pas) | Replacé après `.of_match_table`. |
| 0016 NPU | Fuzz : `source "drivers/misc/armchina-npu/Kconfig"` après `endmenu` | Replacé dans le menu. |
| 0042 son | Amont : `hdmi_codec_startup()` passé à `guard(mutex)` | `goto err` → `return ret`. |
| 0050 (BOOKWORM) | Compilation des 73 dossiers touchés : 2 erreurs | `of_drm_get_panel_orientation()` → `drm_of_get_panel_orientation()` (`cix_edp_panel`) ; `HCS_U1/U2_LATENCY` → `FIELD_GET()` (`xhci-plat`, détection LPM en ACPI). |

Contrôles (2026-10-30) : `check-strict` 50/50 identique à l'arbre de portage ; audit
d'emplacement (`anchors.py`) ; arbre préparé par `bookworm-sky1-build.sh --kernel 7.3.1-stable
--skip-build` (extras 9001-9009 et 5 fixes appliqués comme sur 7.2.13, options REQUIRED/FORCE OK,
options Sky1 de la config identiques à 7.2.13) ; les 73 dossiers de `.c` touchés + `drivers/pci`
+ les 4 DTB compilent, aucun avertissement nouveau par rapport au build 7.2.13. Pas encore
compilé en entier ni démarré.

---

# Historique : portage 7.0 → 7.2 (BOOKWORM)

Série `patches-next` de [Sky1-Linux/linux-sky1](https://github.com/Sky1-Linux/linux-sky1)
(43 patches, dernier commit amont 57e018a du 2026-02-28, base 7.0) portée sur **Linux 7.2.11**
le 2026-10-16, + deux patches BOOKWORM : `0044` (adaptation aux API 7.2) et `0045` (correctifs constatés au boot). Utilisée par `config/kernels/7.2.11-stable.conf` (`SKY1_PATCHES_LOCAL`).

S'applique en mode strict (`git apply`, sans fuzz) sur un `linux-7.2.11` vierge.
Chaque patch garde son en-tête d'origine (auteur, message) ; une ligne indique le portage :

- `[ported to Linux 7.2 by BOOKWORM: conflicts with upstream 7.2 resolved]` : conflits résolus à la main
- `[rebased on Linux 7.2 by BOOKWORM: context refreshed]` : contenu identique, contexte remis à jour

## Méthode

1. Référence : 7.0 vierge + série d'origine (s'applique sans conflit), un tag par patch.
2. Port : 7.2.11 + série, patch par patch. Conflits résolus par fusion à trois voies
   (base = réf avant le patch, constructeur = réf après, amont = 7.2 avant le patch).
3. Contrôles : lignes ajoutées/retirées identiques à la référence (hors fichiers adaptés),
   audit d'emplacement des ajouts (ligne d'ancrage), compilation des sous-systèmes touchés,
   simulation de la config du build (FORCE_BUILTIN / FORCE_DISABLED).

## Adaptations par patch

| Patch | Conflit | Résolution |
|---|---|---|
| 0001 DT | `sky1.dtsi` / `sky1-orion-o6.dts` amont réécrits en 7.2 | Version constructeur entière (celle attendue par tous les pilotes Sky1). Les 4 DTB compilent, y compris `sky1-xcp` (nouveau en 7.2). |
| 0003 clk | `source "drivers/clk/cix/Kconfig"` placé par le fuzz après une aide Kconfig | Replacé après `drivers/clk/bcm/Kconfig`. |
| 0004 reset | `reset-sky1.c` entré en amont (compatible `cix,sky1-system-control`) | Pilote constructeur (`cix,sky1-src` / `-fch`, utilisés par le DT constructeur). `RESET_SKY1` déclaré une seule fois (entrée amont + `default ARCH_CIX`). |
| 0005 mailbox | API 7.2 : `mailbox.h` supprimé, `TXDONE_BY_*` → `MBOX_TXDONE_BY_*` | Pilote constructeur adapté. |
| 0006 SCMI | Bloc ACPI placé par le fuzz avant l'allocation de `scmi_dev` (NULL deref en ACPI) | Replacé après `device_set_node()`. |
| 0008 PCIe | Amont 7.2 : quirks ASPM, `max_link_speed`, `read_sz`, `rp_readl/writel`, HPA | `pcie-cadence.h` : infra HPA retirée comme le constructeur, ajouts 7.2 conservés (`max_link_speed`, `quirk_broken_aspm_*`, accès config 32 bits `read_sz`, `rp_readl/writel`) + `ecam_support_flag`. `pcie-cadence-host.c` : définitions locales constructeur + `../../pci.h` + `max_link_speed`. `of.c` : version amont (même intention). Tout le dossier Cadence compile (sky1, j721e, sg2042). |
| 0009 PHY | `source "drivers/phy/cix/Kconfig"` placé par le fuzz **dans** une aide Kconfig → `PHY_CIX_*` invisibles | Replacé après `drivers/phy/cadence/Kconfig` (et `cix/` après `cadence/` dans le Makefile). |
| 0010 USB | 7.2 : USBSS + USBSSP unifiés dans `cdns.ko`, `USB_CDNSP*` supprimés, `cdns_host_init` non exporté | Pas de pilote `cdnsp-plat` séparé : `cdns3-plat.c` amont reconnaît `cdns,usbssp` (DRD conservé, PHY `cdnsp,usbN-phy`, autosuspend 200 ms). `USB_CDNSP_SKY1` dépend de `USB_CDNS3`. Dans le track : `USB_CDNSP_GADGET` → `USB_CDNS3_HOST` + `USB_CDNS3_GADGET`. |
| 0011 panthor | 7.2 : registres par bloc (`panthor_*_regs.h`), `gpu_read(iomem, …)`, init cohérence déplacée dans `panthor_gpu.c`, objets GEM non shmem | Une seule `panthor_gpu_coherency_init()` (amont) avec la logique Sky1 (ACE-Lite forcé, `force_noncoherent`) ; elle renseigne `coherency_mode` (code constructeur) **et** `selected_coherency` (lu par Mesa). `coherency_set` : nouvelle API + `SHAREABLE_CACHE`. `GPU_COHERENCY_SHAREABLE_CACHE` et registres PBHA dans `panthor_gpu_regs.h`. `panthor_is_sky1()` exporté. |
| 0014 son | `SND_HDA_CIX_IPBLOQ` déplacé par le constructeur (doublon) ; indentation `alc269.c` | Entrée constructeur + `depends on ARCH_DMA_ADDR_T_64BIT` (amont 7.2). Fixup `ALC256_FIXUP_CIX_PHECDA` conservé. |
| 0017 pmdomain/cpufreq | `scmi_pm_domain_remove()` : nettoyage parent/enfant amont ; `topology_update_freq_ref()` placé par le fuzz avant la mise à jour des fréquences | Nettoyage amont sous la garde `if (np)` du constructeur. `topology_update_freq_ref()` après `cpufreq_frequency_table_cpuinfo()` réussi (boost). |

| 0044 (BOOKWORM) | Pilotes constructeur écrits pour les API 7.0 : erreurs à la compilation complète (non vues au portage, qui ne compilait que les sous-systèmes en conflit) | `clk_ops.round_rate` → `.determine_rate` (`clk-sky1-audss`) ; DRM `drm_atomic_state` → `drm_atomic_commit` ; `DRM_COLOR_FORMAT_*` → `BIT(DRM_OUTPUT_COLOR_FORMAT_*)` (mêmes valeurs) ; `drm_atomic_private_obj_init()` sans état initial → `.atomic_create_state` (modèle komeda) ; `drm_panel_init()` → `devm_drm_panel_alloc()` ; `strncpy` → `strscpy` (VPU). Contrôle : les 73 dossiers de `.c` touchés par la série compilent avec la config du build. |
| 0045 (BOOKWORM) | Défauts constatés au premier boot 7.2.11 | linlon-dp : `aperture_remove_all_conflicting_devices()` avant `devm_drm_dev_alloc()` (simpledrm restait affiché comme 2ᵉ écran « Inconnu » dans GNOME). amvx : un firmware en échec n'est plus réutilisé par le cache et `mvx_fw_cache_get()` renvoie `-ENOENT` au lieu d'inscrire la session (sinon timeout puis `list_add corruption`, use-after-free de `session->fw_event`). NPU : `IRQF_ONESHOT` retiré (pas de handler threadé). Watchdog : `WQ_PERCPU`. |
| 0046 (BOOKWORM, 2026-10-19) | VPU bloqué si un lecteur se déplace dans la vidéo pendant la mise en route (Showtime reprend à la dernière position) : `STREAMON(CAPTURE)` → `-EINVAL`, le firmware refuse un vidage de sortie (« Output flush only allowed when stopped, or after response _SEQUENCE_PARAMETERS ») car le pilote croit encore avoir les paramètres de séquence, oubliés par le firmware au vidage de l'entrée | `mvx_session_streamoff()` : `received_seq_param` remis à zéro quand le port d'entrée est vidé. Reproduit 3/3 (seek avec vidage 10 ms après PAUSED), corrigé 3/3, autres seeks inchangés ; module testé à chaud, 0 WARNING ; série 46/46 stricte. |
| 0047 (BOOKWORM, 2026-10-21) | Activer le HDR dans les paramètres de GNOME fait planter le noyau et gnome-shell (constaté par l'utilisateur) : le chemin HDR du DP/HDMI n'est pas utilisable | `trilin_dp_add_properties()` : `Colorspace` et `HDR_OUTPUT_METADATA` ne sont plus attachés au connecteur, sauf avec le paramètre `trilin_dpsub.hdr=1`. Sans ces propriétés, mutter ne propose plus le HDR. `max_bpc` (10 bits) et les autres propriétés inchangés. Module compilé sans avertissement, série 47/47 stricte. |
| 0048 (BOOKWORM, 2026-10-21) | Son HDMI perdu jusqu'au redémarrage après un réveil de l'écran : le lien DP remonte alors que l'I2S tourne, la file audio du contrôleur ne se resynchronise pas (`SEC0_AUDIO_FIFO_READY` = 0) | `trilin_dp_prepare()` : `reset_dp_and_reinit()` (réinitialisation complète, comme au démarrage) avant la remontée du lien si l'audio tourne ; paramètre `trilin_dpsub.audio_reset` (défaut 1, 0644). Testé : 5 réveils (dont 2 après 15 min), son revenu à chaque fois. Module compilé sans avertissement, série 48/48 stricte. |
| 0049 (BOOKWORM, 2026-10-24) | GPU perdu jusqu'au redémarrage, environ une fois par jour : les 8 CSG ne répondent plus, `Failed to stop MCU`, `AS_ACTIVE bit stuck`, `Soft reset timeout`, puis « Failed to boot MCU after reset, making device unusable » ; le bureau repart en rendu logiciel | `panthor_device_reset_work()` : si le MCU ne redémarre pas, remise à zéro par la ligne de reset du GPU (`gpu_reset`, comme au sondage), puis nouvelle remise à zéro lente avant d'abandonner (`panthor_gpu_sky1_reset_pulse()` dans `panthor_gpu.c` : IRQ masquée, requêtes en attente abandonnées). Paramètres `panthor.sky1_hard_reset` (défaut 1) et `panthor.sky1_hard_reset_test` (essai : prend ce chemin à la prochaine remise à zéro). Module compilé sans avertissement (W=1), série 49/49 stricte. Validé (2026-10-24) : blocage provoqué, GPU récupéré dans la même seconde, session relancée avec l'accélération, glmark2 2862 ensuite. Dans le noyau 7.2.12-2. **v2 (2026-10-26)** : panique (SError) pendant une récupération sur le Kingston (4 VLC) : `panthor_vm_free()` lisait `AS_STATUS` pendant l'impulsion de reset → verrou `as.slots_lock` tenu de l'impulsion jusqu'à la fin du soft reset et de l'allumage du L2 (`panthor_mmu_sky1_block_as()` / `_unblock_as()`). Validé : 6 blocages provoqués (4 glmark2), 6 récupérations, 0 SError, gnome-shell gardé. Pour le noyau 7.2.12-3. |
| 0051 (BOOKWORM, 2026-11-12) | Un boîtier de capture HDMI (Elgato 4K S, derrière le convertisseur DP→HDMI Parade PS186 de la carte) enregistre du silence en 48 kHz alors que sa sortie HDMI (passthrough) a le son ; en 44,1 kHz le son est capté | `dptx_audio_setup()` : l'octet de « channel status » fréquence / précision d'horloge (`TRILIN_DPTX_SEC0_CS_FREQ_CLOCK_ACCURACY`, 0x94c) est pris par le contrôleur avec le premier bit transmis en bit 0, alors que les constantes `DPTX_CS_SAMPLING_FREQ_*` sont écrites dans l'ordre de transmission : 48 kHz (`0x40`) était annoncé comme 44,1 kHz. `bitrev8()` sur cet octet seulement ; l'octet longueur / fréquence d'origine (0x948) est laissé tel quel (inversé lui aussi : capture déformée en 44,1 kHz). Trouvé à chaud par écriture du registre (`0x02` → son capté), puis module de test : 32 kHz (`0x03`), 44,1 kHz (`0x00`), 48 kHz (`0x02`) captés proprement, son de l'écran inchangé. Fréquences > 48 kHz non testées. Série stricte. |
| 0012 affichage (BOOKWORM, 2026-10-18) | Licence : 8 fichiers HDCP de Trilinear Technologies (`drivers/gpu/drm/cix/dptx/hdcp/` : `hdcp2_hw_tx.[ch]`, `hdcp2_key_drvn_tx.[ch]`, `hdcp2_tx_state.[ch]`, `dptx_reg.h`, `dptx_aux_reg.h`) marqués « CONFIDENTIAL AND PROPRIETARY », sans licence GPL | Retirés avec l'option `TRILIN_DP_HDCP_VALIDATION` (validation HDCP « pré-silicium », désactivée) et ses 3 lignes de Makefile ; `cix_hdcp_ioctl.c` garde ses fonctions vides et ne les inclut plus. Ne change rien au noyau compilé. Fait avec `tools/portage-sky1/fixpatch.sh 0012`. Contrôle : série 45/45 stricte, identique à l'arbre de portage ; `trilin-dpsub` compile sans avertissement ; `PATCHES_EXTRA` et `FIXES` s'appliquent. |

Tous les autres patches (0012 affichage, hors retrait HDCP ci-dessus, 0013 réseau, 0015 VPU, 0016 NPU, 0019-0043 dont les
correctifs DP/HDMI/audio) s'appliquent tels quels ou avec simple rafraîchissement de contexte
(leurs erreurs de compilation dues aux API 7.2 sont corrigées à part, dans 0044).

## Correctifs locaux (patches/fixes) sur 7.2

- `FIXES` (scripts Python) : tous OK.
- `PATCHES_EXTRA` : 9001-9005, 9007-9009 s'appliquent. 9006 inutile (`parade,ps185hdm` en amont).
