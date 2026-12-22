# Report Manager en el Online Package Manager (OPM) de Lazarus

El *Online Package Manager* es el gestor de paquetes integrado en el IDE de
Lazarus (menú **Paquete → Online Package Manager**). Descarga la lista central
`https://packages.lazarus-ide.org/packagelist.json`, baja el zip de cada paquete,
lo descomprime en `<config de Lazarus>/onlinepackagemanager/packages/`, compila
los `.lpk` y, si son de diseño, los instala en el IDE (que se recompila).

Este documento explica qué contiene el paquete OPM de Report Manager, cómo se
regenera y valida, cómo se envía al repositorio central y cómo se publican las
actualizaciones. Todo lo descrito sobre formatos sale del código de OPM
(`C:\lazarus\components\onlinepackagemanager\`, Lazarus 4.8), no de memoria.

**Nada de esto sube ficheros a ningún sitio**: el script solo genera artefactos
en `build\opm\out\`.

## 1. Qué contiene

### Paquetes Lazarus

| Paquete (`.lpk`) | Ruta en el zip | Contenido | Requiere |
|---|---|---|---|
| `reportman_rtl` | `packages/fpc/` | Motor no visual: modelo de informe, evaluador, datos (Zeos, SQLdb para las conexiones FireDAC: SQLite, PostgreSQL, MySQL/MariaDB, Firebird, SQL Server, Oracle, ODBC; texto) y exportación PDF/SVG/HTML/CSV/texto/metafile. Unidades de la raíz + `rtl_fpc/`. | `FCL(1.0)`, `zcomponent(8.0)` |
| `reportman_lcl` | `packages/fpc_lcl/` | Runtime LCL: `TLCLReport`, vista previa, configuración de página, parámetros, impresión (`lcl/`). | `reportman_rtl(4.0.25)`, LCL, Printer4Lazarus, `FCL(1.0)`, DateTimeCtrls |
| `reportman_designlcl` | `packages/fpc_lcl/` | Diseñador visual embebible `TRpDesignerLCL` (`design_lcl/`). | `reportman_rtl(4.0.25)`, `reportman_lcl(4.0.25)`, LCL, `FCL(1.0)`, TurboPowerIPro, SynEdit |

Los tres son **RunAndDesignTime**: cada uno registra componentes en la paleta
*Reportman* (`Register` en `rpmreg.pas`, `lcl/rpreglcl.pas` y
`design_lcl/rpmregdesignlcl.pas`) y a la vez los usan las aplicaciones en
tiempo de ejecución (`TRpDesignerLCL` también). Un paquete `DesignTime` no se
podría usar desde un proyecto y uno `RunTime` no registraría la paleta. OPM
instala en el IDE los paquetes RunAndDesignTime, así que tras instalarlos el
IDE se recompila.

Metadatos que viven en los `.lpk` (OPM los lee de ahí al crear el paquete):
`Author` (Toni Martir), `Description` (inglés), `License` (MPL 1.1, con la GPL
como alternativa; ver `LICENSE.TXT`), `Version` = `RM_VERSION` de
`rpmdconsts.pas` (4.0.25 → Major 4, Release 25) y las dependencias con su
versión mínima. Las versiones mínimas entre los tres paquetes de Report Manager
son la propia versión del producto, para no mezclar paquetes de versiones
distintas; `zcomponent(8.0)` es la versión de Zeos probada y la que ofrece OPM
(paquete *ZeosDBO*, que contiene `zcomponent.lpk` 8.0). Al instalar Report
Manager, OPM detecta la dependencia y propone instalar ZeosDBO.

Metadatos que **no** están en los `.lpk` sino en el JSON (en el formulario de
OPM se rellenan a mano; aquí son parámetros del script):

| Campo JSON | Valor por defecto | Parámetro |
|---|---|---|
| `Name` / `DisplayName` | `Report Manager` | `-DisplayName` |
| `Category` | `Reporting` | `-Category` |
| `HomePageURL` | `https://reportman.es` | `-HomePageURL` |
| `DownloadURL` (*Update link (JSON)*) | `https://reportman.es/opm/update_ReportManager.json` | `-UpdateBaseURL` |
| `SVNURL` | `https://github.com/tonimartir/reportmandelphi` | `-SVNURL` |
| `CommunityDescription`, `ExternalDependecies` | textos en inglés | `-CommunityDescription`, `-ExternalDependencies` |
| `LazCompatibility` | `Trunk, 4.8.0, 4.6.0, …, 3.0.0` | `-LazCompatibility` |
| `FPCCompatibility` | `3.2.2` | `-FPCCompatibility` |
| `SupportedWidgetSet` | `win32/win64, gtk2, gtk3, qt, qt5, qt6, cocoa` | `-SupportedWidgetSet` |
| `PackageBaseDir` | `reportman` | `-BaseDir` |

Las compatibilidades solo se muestran y sirven para filtrar en OPM; no
bloquean la instalación. Probado: Lazarus 4.8 (Windows, win32) y Lazarus 3.0
(Linux, gtk2), ambos con FPC 3.2.2; con Lazarus 4.8 en Linux los tres
paquetes y el selftest del diseñador pasan también con `--ws=qt5` y
`--ws=qt6` (con `--ws=gtk3`, alfa en Lazarus 4.8, compilan pero el selftest
falla). `Trunk`, `qt` (Qt4) y `gtk3` los añadió el mantenedor de OPM al
aceptar el paquete, tras probarlos él con Lazarus *main* (sección 4,
«Aceptación»); el script los mantiene para no quitarlos en el siguiente envío.
`cocoa` se añadió el 02-10-2026: con Lazarus 4.8 en macOS 11 (Intel), el
árbol montado solo con los ficheros de `opm_files.txt`, con una configuración
de Lazarus vacía, compila los tres paquetes y los cuatro ejemplos con
`--ws=cocoa`, y `pdfconsole` escribe `sales.pdf` (ver `docs/macos.md`).

### Ficheros

`build\opm\opm_files.txt` enumera los **141 ficheros** que necesitan los tres
paquetes: las unidades que FPC compila (también las que no figuran en los
`.lpk` pero se encuentran por la ruta de búsqueda, como `rphtmlparser.pas` o
`rptruetype.pas`), los `.inc` (`rpconf.inc`, `rpfdmidas.inc`, `zconf.inc`),
los `.lfm`, `.lrs` y `.dcr`, los recursos `REPORTMANRES.RES` y
`dbxdrivers.RES`, `MonacoEditorAssets.RES` (editor SQL Monaco del diseñador,
solo Windows: `{$R ../MonacoEditorAssets.res}` en
`design_lcl/rpfrmmonacoeditorlcl.pas`), los `.lpk` con sus `.pas` de paquete y
`LICENSE.TXT`.

La lista se obtuvo con `ppudump` de los `.ppu` de un build Windows
(x86_64-win64) y otro Linux (x86_64-linux, gtk2): son exactamente los
ficheros que FPC abre. Linux usa los mismos salvo el recurso de Monaco. Que
está completa se demuestra compilando desde el zip descomprimido (sección 3).

El zip tiene una sola carpeta raíz y dentro la estructura del repositorio, de
modo que las rutas relativas de los `.lpk` (`..\..\rpsection.pas`,
`..\..\lcl\…`) siguen valiendo:

```
reportman/LICENSE.TXT
reportman/rpsection.pas            (y el resto de unidades del motor)
reportman/rtl_fpc/…
reportman/lcl/…
reportman/design_lcl/…
reportman/packages/fpc/reportman_rtl.lpk
reportman/packages/fpc_lcl/reportman_lcl.lpk
reportman/packages/fpc_lcl/reportman_designlcl.lpk
```

Tamaño: ~4,9 MB comprimido (3,9 MB son el recurso de Monaco). No incluye
nada de Delphi/VCL, binarios ni documentación.

Incluye los ejemplos de `examples/lazarus` (los pidió el mantenedor de OPM,
ver la sección 4): `pdfconsole` (consola, solo `reportman_rtl`, escribe un
PDF), `preview` (`TLCLReport`: vista previa, imprimir, PDF) y `designer`
(`TRpDesignerLCL` dentro de una aplicación). Los tres usan `sales.rep` con los
datos de un `TBufDataset` en memoria (`salesdata.pas`), sin base de datos: el
conjunto de datos `SALES` apunta a una conexión MyBase solo porque el motor
exige una para cada conjunto de datos de un subinforme, y no la abre mientras
la aplicación asigna `DataInfo.ItemByName('SALES').Dataset`.

## 2. Regenerar el paquete

```powershell
build\opm\make_opm_package.ps1                      # solo genera
build\opm\make_opm_package.ps1 -Validate -ValidateWsl   # genera y valida (sección 3)
```

Pasos que hace el script:

1. Lee `RM_VERSION` de `rpmdconsts.pas` y sincroniza en el árbol de trabajo
   la `<Version>` de los tres `.lpk` y la `<MinVersion>` con la que se
   requieren entre ellos (edición de texto, sin reformatear el XML). Si cambia
   algo lo avisa: **hay que hacer commit**, porque el zip sale de git.
2. Extrae de `git archive HEAD` (o `-Ref <commit|tag>`) solo los ficheros de
   `opm_files.txt`, con fin de línea CRLF fijo (`core.autocrlf=true`), y aplica
   el mismo ajuste de versión a la copia (si `HEAD` no lo tenía, lo avisa).
3. Crea el zip como el formulario *Create repository package* de OPM
   (`opkman_createrepositorypackagefrm.pas` + `opkman_zipper.pas`): solo
   ficheros, rutas con `/`, carpeta raíz `reportman/`, nombre
   `DisplayName` sin espacios + `.zip`. Las entradas llevan la fecha del
   commit, así que el mismo commit en la misma zona horaria da el mismo MD5.
4. Escribe los dos JSON con el formato exacto de OPM (fpjson `FormatJSON`,
   `"clave" : valor`, sangría 2, CRLF):
   - `ReportManager.json`: la entrada de la lista de paquetes
     (`PackageData0` + `PackageFiles0`), como `TSerializablePackages.PackagesToJSON`.
     `RepositoryFileSize` = bytes del zip, `RepositoryFileHash` = MD5 en
     minúsculas (`MD5Print(MD5File())`), `RepositoryDate` = `Now` como
     `TDateTime` escrito como `Str()` de FPC (`4.6292…E+004`), rutas con `\/`
     como separador (`"reportman\\/"`, `"packages\\/fpc\\/"`), `PackageType`
     con la codificación antigua de OPM (0 = RunAndDesignTime) y
     `DependenciesAsString` como `TPkgVersion.AsString` (`zcomponent(8.0)`).
   - `update_ReportManager.json`: el JSON externo de actualizaciones, como
     `TUpdatePackage.SaveToJSON` (propiedades en orden alfabético,
     `DownloadZipURL` = `<UpdateBaseURL>ReportManager.zip`).

Salida en `build\opm\out\` (ignorada por git):

| Fichero | Para qué |
|---|---|
| `ReportManager.zip` | Zip de repositorio (central y de actualizaciones) |
| `ReportManager.json` | Entrada para `packagelist.json` del repositorio central |
| `update_ReportManager.json` | JSON de actualizaciones a publicar en `https://reportman.es/opm/` |
| `validate\` | Copias descomprimidas, configuraciones privadas y logs de la validación |

### Mantener la lista de ficheros

Si se añade o quita una unidad del motor, `-Validate` fallará con *Can't find
unit* o *Can't open include file*. Para regenerar la lista:

```bat
packages\fpc\build_fpc.bat
powershell build\opm\make_opm_package.ps1 -RefreshFileList
```

`-RefreshFileList` pasa `ppudump` por los `.ppu` de `packages\*\lib\<target>`
del árbol de trabajo, añade a `opm_files.txt` lo que falte y lista (sin
borrarlo) lo que ya no aparece. Con `-Target x86_64-linux` usa los `.ppu` de
un build hecho en WSL sobre el mismo árbol (`packages/fpc/build_fpc.sh`) y el
`ppudump` de WSL (el de Windows no lee las fechas de un `.ppu` de Linux). Los
ficheros de una sola plataforma (Monaco) aparecen como "no usados" en la
otra: no se deben borrar.

## 3. Validar como un usuario nuevo de OPM

`-Validate` (Windows) y `-ValidateWsl` (Linux en WSL, gtk2) hacen:

1. Compilan `build\opm\opm_check.pas` con FPC y lo ejecutan. Usa el mismo
   código que OPM: lee `ReportManager.json` como `JSONToPackages` (fpjson,
   `VarToDateTime`, conversión `\/` → separador), lee el JSON de
   actualizaciones con `TJSONDeStreamer`, comprueba tamaño y MD5, descomprime
   con `TUnZipper` calculando `IsDirZipped`/`ZippedBaseDir` como
   `TPackageUnzipper` y verifica que cada `.lpk` queda en
   `<packages>/<PackageBaseDir><RelativeFilePath><Name>`.
2. Copian Zeos (`-ZeosDir`, por defecto
   `C:\desarrollo\tools\delphicomponents\zeosxe10`, sin `lib\`) junto al
   paquete, como lo dejaría OPM tras instalar ZeosDBO, y lo registran en una
   configuración de Lazarus **privada** (`lazbuild --pcp=…`), nunca en la del
   IDE del usuario.
3. Compilan los tres paquetes desde la copia descomprimida en orden de
   dependencias y con compilación limpia (`lazbuild -B`), que es lo que hace
   el instalador de OPM (`opkman_installer.pas`: `DoCompilePackage` con
   `pcfCleanCompile`).
4. Compilan los tres ejemplos de `examples/lazarus` desde la misma copia.

Ninguno de los dos prueba un Lazarus de **32 bits**, que es donde falló la
primera revisión (sección 4): el Lazarus de Windows de esta máquina es de 64
bits y en Linux se descartan otras definiciones. Para eso está la imagen
`reportman-linux-builder:fpc3.2.2-laz4.8-win32cross` (la del builder más el
compilador cruzado `i386-win32` de FPC 3.2.2, hecho con `make crossall
crossinstall OS_TARGET=win32 CPU_TARGET=i386` desde `/usr/share/fpcsrc`):
`lazbuild --os=win32 --cpu=i386 --ws=win32` de los tres paquetes. Los `.exe`
que genera se pueden ejecutar en este Windows.

El script termina con código 2 si algo no sale OK. Los logs quedan en
`build\opm\out\validate\`.

### Resultado actual (4.0.16, 2026-09-27)

| Comprobación | Windows (Lazarus 4.8, win32) | Linux (WSL, Lazarus 3.0, gtk2) |
|---|---|---|
| `opm_check` (JSON, MD5, descompresión) | OK | OK |
| `reportman_rtl` (`-B`, primera compilación) | OK | OK |
| `reportman_lcl` (`-B`) | OK | OK |
| `reportman_designlcl` (`-B`) | OK | OK |

Todo compila en una sola pasada desde el zip, con Zeos recién compilado y
una configuración de Lazarus vacía, así que la lista de ficheros está completa.

Antes del commit e1ff3db la segunda compilación fallaba con `Can't find unit
rpsecutil used by rpsubreport`: el ciclo `rpsection` → `rpsubreport` →
`rpsecutil` dejaba `rpsecutil.ppu` con un checksum obsoleto tras una
compilación limpia (ver `CLAUDE.md`). OPM compila cada paquete una sola vez,
así que ese fallo rompería la instalación. Si vuelve a aparecer, el script lo
detecta, prueba a tocar `rpsecutil.pas` y recompilar `reportman_rtl` (solo
para distinguir una regresión de ese problema de un fichero que falte) y
termina con error igualmente.

No se valida la recompilación del IDE que hace OPM al instalar paquetes de
diseño (reemplazaría el `lazarus.exe` del usuario). Para eso, prueba manual en
un Lazarus desechable (sección 6).

### Prueba de instalación real con OPM (4.0.16, 2026-09-30, commit 68032d7)

En un Lazarus 4.8 desechable (contenedor Docker de la imagen
`reportman-linux-builder`, GTK2 en Xvfb, configuración nueva), manejando la
ventana de OPM como un usuario:

1. OPM cargó primero el repositorio oficial (237 paquetes): Report Manager no
   está (solo FortesReport-CE y ZReport).
2. *Options → Remote repository → "…" → Add* `http://localhost:8000/`
   (`ReportManager.json` servido como `packagelist.json` junto al zip). OPM
   mostró *1 repository packages found, containing 3 lpk files, total size
   5.2 MB*, los tres `.lpk` en 4.0.16.0 y la ficha (categoría *Reporting*,
   hash, fecha, página, enlace JSON).
3. Zeos registrado antes (`lazbuild --add-package-link` de los `.lpk` de
   `/opt/zeos`), como lo deja OPM tras instalar ZeosDBO: el resolvedor de
   dependencias de OPM solo mira los paquetes de su lista.
4. *Install*: descargó y extrajo el zip en
   `onlinepackagemanager/packages/reportman/`, compiló los tres paquetes,
   preguntó *rebuild Lazarus with profile: Normal IDE?* y, con *Yes*,
   recompiló y reinició el IDE.
5. El IDE nuevo tiene la pestaña **Reportman** en la paleta (10
   componentes). Un proyecto con `TRpDesignerLCL` (y un `TRpReport` nuevo:
   `Execute` necesita `Report` o `Filename`, como `rpmdesignervcl`) compila
   con los paquetes instalados y abre el diseñador.

## 4. Enviar el paquete al repositorio central

Según el código de OPM y su wiki
(<https://wiki.freepascal.org/Online_Package_Manager>), hay dos caminos. En
ambos el mantenedor de OPM revisa el paquete (malware, licencia…) antes de
añadirlo a `packagelist.json`.

**A. Desde el IDE (formulario de OPM).** En **Paquete → Online Package
Manager**, botón **Create → Create repository package**. El botón **Create**
solo aparece con el perfil de usuario avanzado (`tbCreate.Visible :=
Options.UserProfile = 1` en `opkman_mainfrm.pas`): **Options → Profiles →
Advanced user**. *Submit* no sube el zip generado por el script: vuelve a
comprimir la carpeta elegida y genera su propio JSON con los campos del
formulario, así que la carpeta tiene que ser una extracción limpia del zip y
los campos, los de la tabla de la sección 1.

1. *Package directory*: la carpeta `reportman` **descomprimida del zip
   generado** (por ejemplo `build\opm\out\validate\win\packages\reportman`
   antes de compilar, o una extracción limpia). No la raíz del repositorio:
   OPM busca `.lpk` recursivamente y metería el `reportman.lpk` histórico y
   los de `tests/`, y además comprimiría todo el repositorio.
2. En el nodo raíz: *Category* `Reporting`, *Display name* `Report Manager`,
   *Home page*, *Update link (JSON)*
   `https://reportman.es/opm/update_ReportManager.json`, *SVN*, *Community
   description* y *External dependencies* (los valores de la tabla de la
   sección 1). Marcar *JSON for updates* si se quiere que genere también el
   JSON de actualizaciones.
3. En cada `.lpk`: compatibilidad de Lazarus y FPC y widgetsets. Versión,
   descripción, autor, licencia y dependencias salen del `.lpk`.
4. **Create** genera el zip y los JSON en local (equivalentes a los del
   script). **Submit** vuelve a comprimir la carpeta y sube por HTTP el zip,
   `ReportManager.json` y, si se marcó, `update_ReportManager.json` a
   `lazarusopm.org` (`http://lazarusopm.org/zip.php` y `json.php`, por HTTP
   sin cifrar; las URL están en base64 en `opkman_const.pas`). Al terminar
   muestra *"Your request will be processed in 24 hours"*. El IDE solo
   comprueba que estén los campos obligatorios (categoría; compatibilidad de
   Lazarus y de FPC y widgetsets de cada `.lpk`): la revisión la hace a mano
   el mantenedor del repositorio central de OPM, que lo añade a
   `packagelist.json` de `packages.lazarus-ide.org`.

   Al recomprimir, OPM excluye por defecto `*.ppu`, `*.o`, `*.compiled`,
   `*.exe`, `*.dll`, `*.zip`, ficheros sin extensión y las carpetas `lib`,
   `backup`, `units`… (`cExcludedFilesDef` / `cExcludedFoldersDef`); por eso
   conviene partir de una extracción limpia, sin compilar.

**Submit no funciona (comprobado el 30-09-2026 con Lazarus 4.8):** el dominio
`lazarusopm.org` ya no existe (NXDOMAIN en los servidores de `.org`, no solo
en un DNS local) y el formulario solo dice *Cannot send file:
"ReportManager.zip"* (`opkman_uploader.pas` se traga la excepción). Queda el
camino B, con los ficheros que genera el botón **Create** del mismo
formulario.

**B. Manual.** Publicar `ReportManager.zip` y `ReportManager.json` (por
ejemplo en `https://reportman.es/opm/` o como adjuntos de una release de
GitHub) y enviar los enlaces a `opm@lazarus-ide.org`, o en el hilo de OPM del
foro de Lazarus (<https://forum.lazarus.freepascal.org/index.php/topic,34297.0.html>).

### Primera revisión (30-09-2026, Werner, mantenedor de OPM)

Con el camino B. Werner no pudo compilar y pidió ejemplos:

- `reportman_rtl`: *unit dbtables* no encontrada. `rpconf.inc` define
  `USEBDE` en todo lo que no es Win64 (`{$IFNDEF WIN64}`); en Linux se quita
  más abajo y nuestras pruebas de Windows eran de 64 bits, así que solo falla
  con un Lazarus de **32 bits**. Arreglado con `{$UNDEF USEBDE}` en el bloque
  `{$IFDEF FPC}`.
- `reportman_lcl`: *rpgraphicex* no encontrada, por la misma causa
  (`EXTENDEDGRAPHICS` en Windows de 32 bits). Arreglado con `{$UNDEF
  EXTENDEDGRAPHICS}` para FPC.
- Al reproducirlo con el compilador cruzado aparecieron además los recursos
  con otras mayúsculas (`reportmanres.RES`, `dbxdrivers.res`,
  `MonacoEditorAssets.res`, `WebMarkdownAssets.res`): en Windows da igual, en
  un sistema de ficheros que distingue mayúsculas no. En FPC se usa ya el
  nombre exacto del repositorio.
- Ejemplos: `examples/lazarus` (sección 1).

Delphi no ve ninguno de estos cambios (todos van en `{$IFDEF FPC}` o en
unidades solo LCL).

### Aceptación (01-10-2026, commit 9233064)

Werner subió el paquete al repositorio central (`PackageData175` de
`https://packages.lazarus-ide.org/packagelist.json`, con el MD5
`b545679adc640421b896979e6094113d` de nuestro zip). Cambió el JSON:

- `LazCompatibility`: añadió `Trunk` (él prueba con Lazarus *main*).
- `SupportedWidgetSet`: añadió `qt` (Qt4, probado en Windows) y `gtk3`
  (probado en Linux). A `reportman_lcl` le falta `gtk3`, que sí está en los
  otros dos, seguramente un descuido: `reportman_designlcl` depende de él.
- **Cocoa (macOS) no compila**; en su opinión, con cambios menores
  funcionaría. Ya compila (02-10-2026): `SupportedWidgetSet` lleva `cocoa`
  desde entonces. Hay que decírselo al enviar la siguiente versión.

Sugerencia para la siguiente versión: los iconos de la paleta solo tenían un
tamaño y se ven mal con DPI altos. El IDE (`TLCLGlyphs`, `GetDefaultGlyph`
de `imglist.inc`) pide también `<Clase>_150` (36×36) y `<Clase>_200`
(48×48). Hecho para los diez componentes, redibujados (los BMP de 16 colores
de Delphi decían «WIN» y «VCL»): los SVG están en `packages/icons` y
`packages/icons/make_icons.sh` (rsvg-convert + lazres) escribe
`lcl/rpreglcl.lrs`, `design_lcl/rpmregdesignlcl.lrs` y
`rtl_fpc/rpmregicons.res` (el motor no usa la LCL, así que no puede usar un
`.lrs`; lo enlaza `rpmreg.pas`). El IDE busca **primero en los recursos del
ejecutable** y después en los `.lrs`: los `.dcr` de Delphi con el mismo
nombre (`rpeval.dcr`, `lcl/rpmaskedit.dcr`…) taparían el icono de 24 px, así
que en FPC no se enlazan (`{$IFNDEF FPC}`). `LclDesignerTest --selftest`
comprueba los tres tamaños de cada componente como los busca el IDE.

Escribirle a él es la vía recomendada, no un plan B: así tiene el contacto
del mantenedor para avisar si el paquete deja de funcionar. Invita a anunciar
el paquete en el foro de Lazarus.

### 4.0.17 (02-10-2026, commit e7cac28)

Segundo envío: macOS (Cocoa), los iconos de la paleta en tres tamaños,
`build/macos/bundle-openssl.sh` y el arreglo de los PDF con fuentes estándar
en Windows. Zip de 191 ficheros, 5.505.210 bytes, MD5
`2892808ec86169db6f680e41a1c2f9b3`. Validado con `-Validate -ValidateWsl`
(Windows y Linux: los tres paquetes y los cuatro ejemplos), con la imagen
`win32cross` (i386-win32: lo mismo) y con `opm_check` sobre el JSON
publicado. En macOS se probaron los mismos ficheros (los de `opm_files.txt`)
en 12888de; desde entonces solo cambian las versiones, `bundle-openssl.sh`
(probado allí) y la tarjeta del invitado (`LclAIChatTest` en macOS, Windows y
Linux).

El JSON publicado es el que genera el script: su `CommunityDescription` por
defecto ya es la que escribió Toni para el primer envío (con la IA y los
ejemplos).

### 4.0.25 (23-12-2026, commit 12af29e3)

Publicado en `https://reportman.es/opm/`; los ficheros de la 4.0.24 quedan en la
VM, en `~/webs/opm-anteriores/4.0.24`. Novedades para quien lo instala: los textos
HTML con listas, tablas, fondos, alineación por párrafo y `{{{ }}}`; las letras que
la fuente no tiene (árabe o japonés en cursiva); los códigos de barras; los esquemas
locales escritos por la IA; las conexiones compartidas con .NET; maestro/detalle con
datos en memoria; y el paquete vuelve a compilar en Windows. Un fichero nuevo,
`rpdbxdotnet.pas`: zip de 201 ficheros, 5.825.091 bytes, MD5
`86c946f0fa827a188b46e35a74294913`.

Validado en Linux con la imagen `reportman-linux-builder` (`--ws=gtk2` y
`--ws=qt6`, los tres paquetes desde el zip; los ejemplos, con gtk2) y en Windows
con Lazarus 4.8 de 32 bits (`-Validate`, los tres paquetes y los ejemplos). macOS no
se validó con el zip.

### 4.0.24 (18-11-2026, commit cf417dd2)

Publicado en `https://reportman.es/opm/`; los ficheros de la 4.0.23 quedan en la
VM, en `~/webs/opm-anteriores/4.0.23`. Novedades para quien lo instala: en una
expresión, un número más un texto que no es un número junta los dos textos
(`POSTEN+UPOS` da `10a`, como `Str(POSTEN)+UPOS`; un texto que es un número se
sigue sumando), y la propiedad de los códigos de barras se llama ECC Level. Sin
ficheros nuevos: zip de 200 ficheros, 5.755.622 bytes, MD5
`ae84cc4e2e2d5d387a7df4169d8e27e9`.

Validado en Linux con la imagen `reportman-linux-builder` (`--ws=gtk2` y
`--ws=qt6`, los tres paquetes desde el zip). macOS y Windows no se validaron
con el zip.

### 4.0.23 (08-11-2026, commit b336ffd6)

Publicado en `https://reportman.es/opm/`; los ficheros de la 4.0.22 quedan en la
VM, en `~/webs/opm-anteriores/4.0.22`. Novedades para quien lo instala: la base
de datos de ejemplo de Reportman AI funciona sin iniciar sesión y se marca DEMO
en todas las listas, una sola lista de esquemas en el copiloto, el editor SQL y
el asistente, esquemas locales también para las conexiones Agent, y cada
ejemplo de la bienvenida deja en el copiloto una petición ya probada, con el
modo Reasoning por omisión. Sin ficheros nuevos: zip de 200 ficheros, 5.755.235
bytes, MD5 `827f602fbfcdd2bacf52868432f705ad`.

Validado en Linux con la imagen `reportman-linux-builder` (`--ws=gtk2` y
`--ws=qt6`, los tres paquetes desde el zip). macOS y Windows no se validaron
con el zip (el diseñador de macOS se compiló y se notarizó en GitHub Actions).

### 4.0.22 (19-10-2026, commit 2332bed5)

Publicado en `https://reportman.es/opm/`; los ficheros de la 4.0.21 quedan en la
VM, en `~/webs/opm-anteriores/4.0.21`. Novedades para quien lo instala: la
ventana de bienvenida del diseñador con los informes de ejemplo sobre SQLite
(`rpsamplesutil.pas` y `design_lcl/rpfrmwelcomelcl.pas`, nuevos en la lista de
ficheros), una base SQLite con ruta relativa se busca junto al informe, y los
esquemas locales para el copiloto (biblioteca con plantillas, bases grandes,
progreso y cancelación, exportar e importar todo). Zip de 200 ficheros,
5.744.845 bytes, MD5 `50f82085cb893b331fa13caf68b6fd5c`.

Validado igual que la 4.0.21: en Linux con la imagen `reportman-linux-builder`
(`--ws=gtk2` y `--ws=qt6`, los tres paquetes desde el zip) y en macOS con
`build/macos/opm-check.sh` (Intel: los tres paquetes, los cuatro ejemplos y
`pdfconsole`). Windows no se validó.

### 4.0.21 (15-10-2026, commit abf949db)

Publicado en `https://reportman.es/opm/`; los ficheros de la 4.0.20 quedan en la
VM, en `~/webs/opm-anteriores/4.0.20`. Novedades para quien lo instala: el
diálogo de inicio de sesión del diseñador ofrece Sign in with Apple y lleva el
logo de cada proveedor (`rploginicons.inc`, nuevo en la lista de ficheros), y
deshacer aplica los historiales del servidor de IA (texto y modos bidi como
listas, cambios del informe sin nombre). Zip de 198 ficheros, 5.690.182 bytes,
MD5 `83018f39fce494ad00297025d6af7dd2`.

Validado desde el zip, con una configuración de Lazarus vacía y Zeos, los tres
paquetes con `-B`: en Linux con la imagen `reportman-linux-builder` (Lazarus
4.8, `--ws=gtk2` y `--ws=qt6`) y en macOS con `build/macos/opm-check.sh`
(Intel: los tres paquetes, los cuatro ejemplos y `pdfconsole`). Windows no se
validó (este PC no tiene Lazarus para Windows).

### 4.0.20 (13-10-2026, commit 6ddf1080)

Publicado en `https://reportman.es/opm/` (zip, `ReportManager.json` y JSON de
actualizaciones); los ficheros de la 4.0.17 quedan en la VM, en
`~/webs/opm-anteriores/4.0.17`. Novedades para quien lo instala: en macOS el
texto se mide, maqueta y pinta con Core Text (`rtl_fpc/rpinfoprovct.pas`,
`lcl/rpcocoatext.pas`, `lcl/rpcocoaprint.pas`) y la impresión desde la vista
previa (panel delante, interlineado, aviso sin impresoras). Zip de 197
ficheros, 5.676.907 bytes, MD5 `c7fb4a424686879f7c68b26720afbeef`.

Validado desde el zip, con una configuración de Lazarus vacía y Zeos, los tres
paquetes con `-B`: en Linux con la imagen `reportman-linux-builder` (Lazarus
4.8, `--ws=gtk2` y `--ws=qt6`) y en macOS con `build/macos/opm-check.sh`
(Intel: los tres paquetes, los cuatro ejemplos y `pdfconsole`). **Windows no
se validó** esta vez: este PC no tiene Lazarus para Windows y la imagen
`win32cross` no se conservó.

## 5. Actualizaciones mediante el JSON externo

El campo `DownloadURL` de la entrada (*Update link (JSON)* en el formulario)
apunta a `https://reportman.es/opm/update_ReportManager.json`. OPM
(`opkman_updates.pas`) lo descarga periódicamente, sin pasar por el
mantenedor:

- Solo lo hace si el usuario tiene activada la opción *Check for updates* en
  las opciones de OPM (en una instalación nueva el valor es *Never*). La URL
  tiene que contener `.json` y devolver 200; se siguen redirecciones.
- Si `Version` de un `.lpk` es mayor que la instalada, OPM marca el paquete
  en la columna *External repository* y **Update → From third party
  repository** descarga `DownloadZipURL`, lo descomprime sobre
  `packages/reportman/` y recompila/instala. Por eso `DownloadZipURL` debe
  apuntar a un zip con la misma estructura (el `ReportManager.zip` generado).
- OPM compara las versiones **como cadenas** (`"4.0.16.0" < "4.0.17.0"`):
  funciona mientras cada componente mantenga el número de cifras (de 4.0.16 a
  4.0.99, o de 4.0.99 a 4.1.0), pero no detectaría por ejemplo 4.0.9 → 4.0.10.
- `ForceNotify` + `InternalVersion` (`-ForceNotify -InternalVersion N`):
  con `ForceNotify` a `true` solo se avisa cuando `InternalVersion` supera la
  que el usuario tenía al instalar; incrementarlo en cada publicación.
- `DisableInOPM: true` deja el paquete gris en OPM (útil si se publica una
  versión rota); el script lo escribe a `false`.

Para publicar una versión: subir `ReportManager.zip` y
`update_ReportManager.json` a `https://reportman.es/opm/` (sustituyendo los
anteriores). El JSON de actualizaciones no cambia la copia del repositorio
central: para que los usuarios nuevos reciban la versión nueva hay que volver
a enviar el paquete (sección 4).

## 6. Lista de comprobación antes de cada envío

1. `RM_VERSION` actualizado en `rpmdconsts.pas`. Ejecutar el script una vez
   (sincroniza los `.lpk`), revisar y hacer commit de los `.lpk`.
2. Si cambiaron las unidades del motor: `build_fpc.bat` +
   `-RefreshFileList` (y `-Target x86_64-linux` tras `build_fpc.sh` en WSL);
   revisar el diff de `opm_files.txt`.
3. `make_opm_package.ps1 -Validate -ValidateWsl` con todo en OK (código de
   salida 0), y los tres paquetes también para Windows de 32 bits con la
   imagen `win32cross` (sección 3).
4. Prueba de instalación real en un Lazarus desechable (instalar recompila el
   IDE): servir un repositorio de prueba con
   `ReportManager.json` copiado como `packagelist.json` junto a
   `ReportManager.zip` (`python -m http.server 8000` en esa carpeta), añadir
   `http://localhost:8000/` en *Options → Remote repository*, instalar Zeos
   antes desde el repositorio oficial (el de prueba solo contiene Report
   Manager), instalar los tres paquetes, comprobar que el IDE se recompila,
   que aparece la paleta *Reportman* y que el diseñador abre.
5. Revisar los campos del JSON: categoría, compatibilidades (solo versiones
   probadas), URLs, descripciones.
6. Publicar `ReportManager.zip` y `update_ReportManager.json` en
   `https://reportman.es/opm/` **antes** de enviar, para que el enlace de
   actualizaciones ya funcione cuando el mantenedor lo revise.
7. Enviar (sección 4) desde el mismo commit con el que se generó el zip y
   etiquetarlo.
8. Tras la aceptación, comprobar en OPM (*Refresh*) que aparece *Report
   Manager* con la versión correcta y que se instala.
