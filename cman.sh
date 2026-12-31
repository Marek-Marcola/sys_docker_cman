#!/bin/bash
#
# Docker/Podman container lifecycle management.

VERSION_BIN="261231"

SN="${0##*/}"
ID="[${SN%.sh}]"

: ${OSN:=""}
: ${OSA:=""}
: ${OSC:=""}

PATH=/usr/local/bin:/usr/sbin:$PATH

shopt -s extglob

ARCHIVE=0
ARCHIVE_DIR="/tmp"
INSTALL_RSYNC=0
INSTALL_RSYNC_HL="$(hostname -s)"
INSTALL_ANPB=0
INSTALL_ANPB_HP="cman"
VERSION=0
STAGE_LIST=0
BACKUP=0
BACKUP_LIST=0
DEBUG=0
DEBUG_OPTS=""
LINK=0
LINK_CLEAN=0
LIST_REG=0
DELETE_REG=0
DELETE_REG_KEEP=20
PULL=0
CHAIN=0
AINIT=0
: ${RUN:=0}
EXEC=0
EVAL=0
CREATE=0
CREATE_UNIT=0
CREATE_PCMK=0
DELETE=0
DELETE_UNIT=0
DELETE_PCMK=0
RESTART=0
RESTART_UNIT=0
RESTART_PCMK=0
ULIST=0
USHOW=0
USTATUS=0
PENABLE=0
PDISABLE=0
PLIST=0
PSHOW=0
PSTATUS=0
ELIST=0
ESHOW=0
ESHOW_RE=""
EEDIT=0
EEDIT_TEMPLATE=0
ALIST=0
ALIST_RE='.*'
AHISTORY=0
AIMAGE=0
AIMAGE_RE=""
ANOTE=0
ATAGS=0
ALOG=0
ADIFF=0
ASTATS=0
HELP=0
: ${QUIET:=0}

PODMAN=""

ARGC=$#
: ${ARGS:=""}
: ${ARGS2:=""}
declare -a OPTS2

s=0

: ${A:=${SN%.sh}}
: ${APN:=$(echo $A|cut -d- -f2)}
: ${API:=$(echo $A|cut -d- -f3-)}
: ${EDIR:="/usr/local/etc/cman.d"}
: ${LDIR:="/usr/local/bin/alias-cman"}
: ${DDIR:="/var/backup/cman"}
: ${COMM:=$(readlink -f ${BASH_SOURCE})}

: ${EDIRP:="$HOME/.cman.d"}
: ${LDIRP:="$HOME/.alias-cman"}

: ${RUN_FG:="-ti --rm"}
: ${RUN_BG:="-d --restart=always"}

if [[ $COMM == *cman-exec.sh ]]; then
  set - -- $*
  AHISTORY=0
  QUIET=1
fi

if [[ -z $OSN ]]; then
  if [[ -f /etc/debian_version ]]; then
    OSV=$(cat /etc/debian_version)
    if expr "$OSV" : kali > /dev/null; then
      OSN=kali
    else
      OSN=debian$(echo $OSV|awk -F. '{print $1}')
    fi
  elif [[ -f /etc/centos-release ]]; then
    OSV=$(cat /etc/centos-release)
    OSN=centos$(echo $OSV|awk '{print $4}'|awk -F. '{print $1}')
  elif [[ -f /etc/rocky-release ]]; then
    OSV=$(cat /etc/rocky-release)
    OSN=rocky$(echo $OSV|awk '{print $4}'|awk -F. '{print $1}')
  elif [[ -f /etc/redhat-release ]]; then
    OSV=$(cat /etc/redhat-release)
    OSN=rhel$(echo $OSV|awk '{print $4}'|awk -F. '{print $1}')
  fi
fi

if [[ -z $OSA ]]; then
  OSA=$(uname -m)
fi

if [[ $(type -t podman) ]]; then
  PODMAN=1
fi

while [ $# -gt 0 ]; do
  case $1 in
    --ver*|-ver*)
      VERSION=1
      shift
      ;;
    --arch*|-arch*)
      ARCHIVE=1
      [[ -n "$2" && ${2:0:1} != "-" ]] && ARCHIVE_DIR="$2" && shift
      shift
      ;;
    --inst*|-inst*)
      INSTALL_RSYNC=1
      [[ -n "$2" && ${2:0:1} != "-" ]] && INSTALL_RSYNC_HL="$2" && shift
      shift
      ;;
    --anpb|-anpb)
      INSTALL_ANPB=1
      [[ -n "$2" && ${2:0:1} != "-" ]] && INSTALL_ANPB_HP="$2" && shift
      shift
      ;;
    --stage|-stage)
      STAGE_LIST=1
      shift
      ;;
    -B)
      BACKUP=1
      BACKUP_LIST=1
      shift
      ;;
    -Bl)
      BACKUP_LIST=1
      shift
      ;;
    -g)
      DEBUG=1
      DEBUG_OPTS="--log-level=debug"
      shift
      ;;
    -A)
      A="$2"
      APN=$(echo $A|cut -d- -f2)
      API=$(echo $A|cut -d- -f3-)
      ID="[$A]"
      shift; shift
      ;;
    -V)
      V="$2"
      shift; shift
      ;;
    -I)
      I="$2"
      shift; shift
      ;;
    -Ed)
      EDIR="$2"
      shift; shift
      ;;
    -Ld)
      LDIR="$2"
      shift; shift
      ;;
    -Lc)
      LINK_CLEAN=1
      QUIET=1
      shift
      ;;
    -L)
      LINK=1
      QUIET=1
      shift
      ;;
    -Ld)
      LDIR="$2"
      shift; shift
      ;;
    -x)
      EVAL=1
      shift
      ;;
    -lr)
      LIST_REG=1
      shift
      ;;
    -dr*)
      DELETE_REG=1
      [[ "$1" != "-dr" ]] && DELETE_REG_KEEP=${1:3}
      shift
      ;;
    -P)
      PULL=1
      shift
      ;;
    -ic)
      CHAIN=1
      shift
      ;;
    -iv)
      EXEC=1
      QUIET=1
      ARGS2=i
      break
      ;;
    --init|-init)
      AINIT=1
      shift
      ;;
    -r)
      RUN=1
      CHAIN=1
      shift
      ;;
    -rs)
      RUN=1
      ARGS="bash -l"
      CHAIN=1
      shift
      ;;
    -rse)
      RUN=1
      OPTS2+=('--entrypoint=["bash","-l"]')
      CHAIN=1
      shift
      ;;
    -e)
      EXEC=1
      QUIET=1
      shift
      ARGS2=$*
      break
      ;;
    -c)
      CREATE=1
      shift
      ;;
    -cu)
      CREATE=1
      CREATE_UNIT=1
      shift
      ;;
    -cp)
      CREATE_PCMK=1
      shift
      ;;
    -d)
      DELETE=1
      shift
      ;;
    -du)
      DELETE_UNIT=1
      shift
      ;;
    -dp)
      DELETE_PCMK=1
      shift
      ;;
    -ru)
      CREATE=1
      CREATE_UNIT=1
      DELETE_UNIT=1
      ALOG=1
      shift
      ;;
    -rp)
      CREATE_PCMK=1
      DELETE_PCMK=1
      ALOG=1
      shift
      ;;
    -R)
      RESTART=1
      shift
      ;;
    -Ru)
      RESTART_UNIT=1
      ALOG=1
      shift
      ;;
    -Rp)
      RESTART_PCMK=1
      shift
      ;;
    -ul)
      ULIST=1
      QUIET=1
      shift
      ;;
    -us)
      USHOW=1
      shift
      ;;
    -u)
      USTATUS=1
      shift
      ;;
    -pe)
      PENABLE=1
      PSTATUS=1
      shift
      ;;
    -pd)
      PDISABLE=1
      PSTATUS=1
      shift
      ;;
    -pl)
      PLIST=1
      QUIET=1
      shift
      ;;
    -ps)
      PSHOW=1
      shift
      ;;
    -p)
      PSTATUS=1
      shift
      ;;
    -l)
      ELIST=1
      shift
      ;;
    -s)
      ESHOW=1
      ESHOW_RE="$2"
      QUIET=1
      shift; shift
      ;;
    -E)
      EEDIT=1
      shift
      ;;
    -Et)
      EEDIT_TEMPLATE=1
      shift
      ;;
    -a)
      ALIST=1
      [[ -n $2 && ${2:0:1} != "-" ]] && ALIST_RE="$2" && shift
      QUIET=1
      shift
      ;;
    -ah)
      AHISTORY=1
      shift
      ;;
    -ai)
      AIMAGE=1
      [[ -n $2 && ${2:0:1} != "-" ]] && AIMAGE_RE="$2" && shift
      QUIET=1
      shift
      ;;
    -an)
      ANOTE=1
      shift
      ;;
    -at)
      ATAGS=1
      shift
      ;;
    -al)
      ALOG=1
      shift
      ;;
    -diff)
      ADIFF=1
      shift
      ;;
    -as)
      ASTATS=1
      QUIET=1
      shift
      ;;
    -h|-help|--help)
      HELP=1
      shift
      ;;
    -q)
      QUIET=1
      shift
      ;;
    --)
      shift
      ARGS2=$*
      break
      ;;
    *)
      OPTS2+=("$1")
      shift
      ;;
  esac
done

if [[ $ARGC -eq 0 && "$A" = "cman" ]]; then
  AIMAGE=1
  QUIET=1
elif [[ $ARGC -eq 0 && $COMM != *cman-exec.sh ]]; then
  AHISTORY=1
  ASTATS=1
elif [[ $ARGC -eq 1 && "${OPTS2[0]}" != "" && $RUN -eq 0 ]]; then
  AIMAGE=1
  AIMAGE_RE=${OPTS2[0]}
  QUIET=1
fi

#
# stage: HELP
#
if (( HELP == 1 )); then
  echo "Container management tools (docker,podman)."
  echo ""
  echo "$SN -ver                      # version"
  echo "$SN -arch [dir]               # archive"
  echo "$SN -inst [host_list]    [-x] # install with rsync"
  echo "$SN -anpb [host_pattern] [-x] # install with ansible"
  echo "$SN -stage                    # stage list"
  echo ""
  echo "$SN -B                        # backup"
  echo "$SN -Bl                       # backup list"
  echo ""
  echo "$SN -L  [-x]                  # link show,run"
  echo "$SN -Lc                       # link check"
  echo ""
  echo "$SN -lr                       # registry list"
  echo "$SN -dr[k] [-x]               # registry delete (default: k[eep]=$DELETE_REG_KEEP)"
  echo ""
  echo "$SN -P                        # image pull"
  echo "$SN -ic                       # image chain"
  echo "$SN -iv                       # alias: -e i"
  echo ""
  echo "$SN -init [-x]                # app init show,run"
  echo "$SN -r [opts2] [-- args2]     # app run"
  echo "$SN -rs                       # alias: -r -- bash -l"
  echo "$SN -rse                      # alias: -r --entrypoint=[\"bash\",\"-l\"]"
  echo "$SN -e [args2]                # app exec"
  echo ""
  echo "$SN -d                        # app delete"
  echo "$SN -c                        # app create"
  echo "$SN -R                        # app restart"
  echo ""
  echo "$SN -du                       # app delete  unit"
  echo "$SN -cu                       # app create  unit"
  echo "$SN -ru                       # alias: -du -cu -al"
  echo "$SN -Ru                       # app restart unit"
  echo ""
  echo "$SN -dp                       # app delete  pcmk"
  echo "$SN -cp                       # app create  pcmk"
  echo "$SN -rp                       # alias: -dp -cp -al"
  echo "$SN -Rp                       # app restart pcmk"
  echo ""
  echo "$SN -a  [re]                  # app list"
  echo "$SN -ah                       # app history"
  echo "$SN -ai [re]                  # app image"
  echo "$SN -an                       # app note"
  echo "$SN -at                       # app tag"
  echo "$SN -al                       # app log"
  echo "$SN -diff                     # app fs diff"
  echo ""
  echo "$SN -ul                       # unit list"
  echo "$SN -us                       # unit show"
  echo "$SN -u                        # unit status"
  echo ""
  echo "$SN -pe                       # pcmk enable"
  echo "$SN -pd                       # pcmk disable"
  echo "$SN -pl                       # pcmk list"
  echo "$SN -ps                       # pcmk show"
  echo "$SN -p                        # pcmk status"
  echo ""
  echo "$SN -l                        # env list"
  echo "$SN -s [re]                   # env show"
  echo "$SN -E                        # env edit"
  echo "$SN -Et                       # env edit with template"
  echo ""
  echo "$SN [re]                      # app image"
  echo ""
  echo "common opts:"
  echo "  -g  - debug"
  echo "  -A  - container name"
  echo "  -V  - image version"
  echo "  -I  - image name"
  echo "  -Ed - env  dir (edir: $EDIR)"
  echo "  -Ld - link dir (ldir: $LDIR)"
  echo ""
  echo "env files: /usr/local/etc/cman.env $EDIR/\$A \$HOME/.cman.env .cman.env \$CMANENV"
  echo ""
  echo "env variables used in env file:"
  echo "  \$V    - image version"
  echo "  \$I    - image name"
  echo "  \$WDIR - work directory"
  echo "  \$OPTS - docker options (array)"
  echo "  \$INIT - init commands  (array)"
  echo "  \$DOCS - documentation"
  echo ""
  echo "env variables available in env file:"
  echo "  \$A    - container name"
  echo "  \$APN  - app name"
  echo "  \$API  - app id"
  echo ""
  echo "note:"
  echo "  cm -L -x           # link"
  echo ""
  echo "  c-apn-api -init -x # init"
  echo ""
  echo "  c-apn-api -E       # env edit"
  echo "  c-apn-api -P       # image pull"
  echo ""
  echo " ---- deployment: docker"
  echo "  c-apn-api -d       # delete container"
  echo "  c-apn-api -E       # env edit"
  echo "  c-apn-api -r       # run foreground (for verification)"
  echo "  c-apn-api -c       # run background"
  echo ""
  echo " ---- deployment: podman"
  echo "  c-apn-api -du      # delete container & unit"
  echo "  c-apn-api -E       # env edit"
  echo "  c-apn-api -r       # run foreground (for verification)"
  echo "  c-apn-api -cu      # create unit & container"
  echo ""
  echo " ---- deployment: pacemaker"
  echo "  c-apn-api -dp      # delete container & package"
  echo "  c-apn-api -E       # env edit"
  echo "  c-apn-api -r       # run foreground (for verification)"
  echo "  c-apn-api -cp      # create package & container"
  exit 0
fi

#
# stage: FUNCTIONS
#

# get ipv4 of network interface
ipa() {
  ifconfig $1 | grep mask | awk '{print $2}'
}

# get ipv4 of host name
n2a() {
  getent -i ahostsv4 $1 | head -1 | awk '{print $1}'
}

#
# stage: CONFIG
#
for f in /usr/local/etc/cman.env $EDIR/$A $HOME/.cman.env .cman.env $CMANENV; do
  if [[ -e $f ]]; then
    [[ -n $EFILE ]] && EFILE="$EFILE $f" || EFILE="$f"
    . $f
  fi
done

if [[ -z $ETEMPLATE ]]; then
ETEMPLATE=': ${V:=x.y.z}
: ${I:=scr.dc.local:5443/is/repo:$V}
OPTS=(
)'
fi

if [[ -z $PCMK_TYPE ]]; then
  if [[ $(type -t podman) ]]; then
    PCMK_TYPE="ocf:heartbeat:podman"
  else
    PCMK_TYPE="ocf:heartbeat:docker"
  fi
fi

: ${PCMK_ATTR:="image=$I name=$A allow_pull=true"}
: ${PCMK_BASE:=""}
: ${PCMK_OPTS:=""}

#
# stage: VERSION
#
if (( VERSION == 1 )); then
  echo "${0##*/}  $VERSION_BIN"
  if [[ $(type -t docker) ]]; then
    set -ex
    docker --version
    { set +ex; } 2>/dev/null
  fi
  if [[ $(type -t podman) ]]; then
    set -ex
    podman --version
    { set +ex; } 2>/dev/null
  fi
  if [[ $(type -t containerd) ]]; then
    set -ex
    containerd --version
    { set +ex; } 2>/dev/null
  fi
  exit 0
fi

#
# stage: ARCHIVE
#
if (( ARCHIVE == 1 )); then
  (( s != 0 )) && echo; (( ++s ))
  echo "$ID: stage: ARCHIVE (DIR=$ARCHIVE_DIR)"

  if [ ! -d "$ARCHIVE_DIR" ]; then
    echo "$ID: E: arch dir not found: $ARCHIVE_DIR"
    exit 1
  fi

  if [ ! -f cman.sh ]; then
    echo "$ID: E: no files to archive"
    exit 1
  fi

  D=sys_docker_cman_$(date "+%y%m%d%H%M")
  F=$ARCHIVE_DIR/$D.tar

  set -x
  tar cf $F --transform "s|^|$D/|" LICENSE README* *.sh
  gzip -f $F
  ls -ogh --time-style=long $F.gz
  { set +x; } 2>/dev/null

  exit 0
fi

#
# stage: INSTALL-RSYNC
#
if (( INSTALL_RSYNC == 1 )); then
  (( s != 0 )) && echo; (( ++s ))
  echo "$ID: stage: INSTALL-RSYNC (EVAL=$EVAL HL=$INSTALL_RSYNC_HL)"

  [[ $EVAL -ne 1 ]] && EVAL_OPT="-n" || EVAL_OPT=""

  PBDIR=/pub/pkb/pb/playbooks/999212-cman/files

  if [[ -f README.md ]] && [[ -f cman.sh ]]; then
    for h in ${INSTALL_RSYNC_HL//,/ }; do
      set -ex
      rsync -ai $EVAL_OPT cman.sh $h:/usr/local/bin/cman.sh
      rsync -ai $EVAL_OPT cman.sh $h:/usr/local/bin/cman-exec.sh
      rsync -ai $EVAL_OPT zlocal-cman.sh $h:/etc/profile.d
      { set +ex; } 2>/dev/null
    done
    if [[ -d $PBDIR ]]; then
      set -ex
      rsync -ai $EVAL_OPT cman.sh $PBDIR
      rsync -ai $EVAL_OPT zlocal-cman.sh $PBDIR
      { set +ex; } 2>/dev/null
    fi
  elif [[ -f $PBDIR/cman.sh ]]; then
    for h in ${INSTALL_RSYNC_HL//,/ }; do
      set -ex
      rsync -ai $EVAL_OPT $PBDIR/cman.sh $h:/usr/local/bin/cman.sh
      rsync -ai $EVAL_OPT $PBDIR/cman.sh $h:/usr/local/bin/cman-exec.sh
      rsync -ai $EVAL_OPT $PBDIR/zlocal-cman.sh $h:/etc/profile.d
      { set +ex; } 2>/dev/null
    done
  fi

  exit 0
fi

#
# stage: INSTALL-ANPB
#
if (( INSTALL_ANPB == 1 )); then
  (( s != 0 )) && echo; (( ++s ))
  echo "$ID: stage: INSTALL-ANPB (EVAL=$EVAL HP=$INSTALL_ANPB_HP)"

  if [ ! $(type -t anpb) ]; then
    echo "$ID: E: command not found: anpb"
    exit 1
  fi

  [[ $EVAL -ne 1 ]] && EVAL_OPT="--check --diff" || EVAL_OPT=""

  set -ex
  anpb cman_install.yml -e h=$INSTALL_ANPB_HP $EVAL_OPT
  { set +ex; } 2>/dev/null

  exit 0
fi

#
# stage: STAGE-LIST
#
if (( STAGE_LIST == 1 )); then
  cat $COMM | grep '^#' | grep 'stage:'
  exit 0
fi

#
# stage: INFO
#
if (( QUIET == 0 )); then
  (( s != 0 )) && echo; (( ++s ))
  echo "$ID: stage: INFO"

  [[ -n $INFO ]] && echo "info      = $INFO"
  echo "cwd       = $(pwd -P)"
  echo "OSN       = ${OSN:-[none]}"
  echo "OSA       = ${OSA:-[none]}"
  echo "efile     = ${EFILE:-[none]}"
  echo "App       = ${A:-[none]}"
  echo "APN       = ${APN:-[none]}"
  echo "API       = ${API:-[none]}"
  echo "Ver       = ${V:-[none]}"
  echo "Img       = ${I:-[none]}"
  echo "wdir      = ${WDIR:-[none]}"
  echo "edir      = ${EDIR:-[none]}"
  echo "ldir      = ${LDIR:-[none]}"
  echo "comm      = ${COMM:-[none]}"
  echo "run_fg    = ${RUN_FG:-[none]}"
  echo "run_bg    = ${RUN_BG:-[none]}"
  echo "pcmk_type = ${PCMK_TYPE:-[none]}"
  echo "pcmk_attr = ${PCMK_ATTR:-[none]}"
  echo "pcmk_base = ${PCMK_BASE:-[none]}"
  echo "pcmk_opts = ${PCMK_OPTS:-[none]}"

  if [ -n "$OPTS" ]; then
    echo "opts      = $(echo ${OPTS[@]}|sed 's/--/\n--/g'|grep -v '^$'|sed '2,$s/^--/            --/')"
  else
    echo "opts      = [none]"
  fi
  if [ -n "$OPTS2" ]; then
    echo "opts2     = ${OPTS2[@]}"
  else
    echo "opts2     = [none]"
  fi

  echo "args      = ${ARGS:-[none]}"
  echo "args2     = ${ARGS2:-[none]}"

  if [ -n "$INIT" ]; then
    echo -n "init      = "
    for s in "${INIT[@]}"; do
      echo "$s"
    done | sed '2,$s/^/            /'
  else
    echo "init      = [none]"
  fi

  if [ -n "$TAGS" ]; then
    echo "tags      = $TAGS"
  fi

  if [ -n "$NOTE" ]; then
    echo "note      = $NOTE"
  fi

  if [ -n "$DOCS" ]; then
    echo -n "docs      = "
    for s in "${DOCS[@]}"; do
      echo "$s"
    done | sed '2,$s/^/            /'
  fi
fi

#
# stage: LINK
#
if (( LINK != 0 )); then
  (( s != 0 )) && echo; (( ++s ))
  echo "$ID: stage: LINK (EVAL=$EVAL)"

  if [[ -d $EDIR ]]; then
    if [[ ! -d $LDIR ]]; then
      echo "$ID: E: directory not found: $LDIR"
      exit 1
    fi

    ls $EDIR/ | \
    while read E; do
      if [[ -x $EDIR/$E ]]; then
        continue
      fi
      if grep -q EXEC=1 $EDIR/$E; then
        LSRC=${COMM%.sh}-exec.sh
      else
        LSRC=${COMM}
      fi
      if [[ ! -f $LDIR/$E ]]; then
        if (( EVAL != 0 )); then
          set -ex
          ln -svr $LSRC $LDIR/$E
          { set +ex; } 2>/dev/null
        else
          echo "ln -svr $LSRC $LDIR/$E"
        fi
      else
        echo "# ln -svr $LSRC $LDIR/$E"
      fi
    done
  fi

  if [[ -d $EDIRP ]]; then
    if [[ ! -d $LDIRP ]]; then
      echo "$ID: E: directory not found: $LDIRP"
      exit 1
    fi

    ls $EDIRP/ | \
    while read E; do
      if [[ -x $EDIRP/$E ]]; then
        continue
      fi
      if grep -q EXEC=1 $EDIRP/$E; then
        LSRC=${COMM%.sh}-exec.sh
      else
        LSRC=${COMM}
      fi
      if [[ ! -f $LDIRP/$E ]]; then
        if (( EVAL != 0 )); then
          set -ex
          ln -svr $LSRC $LDIRP/$E
          { set +ex; } 2>/dev/null
        else
          echo "ln -svr $LSRC $LDIRP/$E"
        fi
      else
        echo "# ln -svr $LSRC $LDIRP/$E"
      fi
    done
  fi
fi

#
# stage: LINK-CLEAN
#
if (( LINK_CLEAN != 0 )); then
  (( s != 0 )) && echo; (( ++s ))
  echo "$ID: stage: LINK-CLEAN (EVAL=$EVAL)"

  if [[ -d $EDIR ]]; then
    if [[ ! -d $LDIR ]]; then
      echo "$ID: E: directory not found: $LDIR"
      exit 1
    fi

    ls $LDIR/ | \
    while read L; do
      if [[ ! -f $EDIR/$L ]]; then
        if (( EVAL != 0 )); then
          set -ex
          rm -f $LDIR/$L
          { set +ex; } 2>/dev/null
        else
          echo "rm -f $LDIR/$L"
        fi
      fi
    done
  fi

  if [[ -d $EDIRP ]]; then
    if [[ ! -d $LDIRP ]]; then
      echo "$ID: E: directory not found: $LDIRP"
      exit 1
    fi

    ls $LDIRP/ | \
    while read L; do
      if [[ ! -f $EDIRP/$L ]]; then
        if (( EVAL != 0 )); then
          set -ex
          rm -f $LDIRP/$L
          { set +ex; } 2>/dev/null
        else
          echo "rm -f $LDIRP/$L"
        fi
      fi
    done
  fi
fi

#
# stage: LIST-REG
#
if (( LIST_REG != 0 )); then
  (( s != 0 )) && echo; (( ++s ))
  echo "$ID: stage: LIST_REG"

  if [ -z "$I" ]; then
    echo "$ID: E: require image"
    exit 1
  fi

  FREPO="is/$(echo $I|awk -Fis/ '{print $2}'|awk -F: '{print $1}')"

  for r in $REGISTRY_HOST; do
    echo | xargs -L1 -t curl --netrc-file $REGISTRY_AUTH -s -k -L $r/v2/$FREPO/tags/list | jq
  done
fi

#
# stage: DELETE-REG
#
if (( DELETE_REG != 0 )); then
  (( s != 0 )) && echo; (( ++s ))
  echo "$ID: stage: DELETE-REG (keep=$DELETE_REG_KEEP,EVAL=$EVAL)"

  if [ -z "$I" -o -z "$REGISTRY_HOST" ]; then
    echo "$ID: E: require image,reg"
    exit 1
  fi

  FREPO="is/$(echo $I|awk -Fis/ '{print $2}'|awk -F: '{print $1}')"

  H="-H Accept:application/vnd.oci.image.manifest.v1+json"
  H="$H -H Accept:application/vnd.oci.image.index.v1+json"
  H="$H -H Accept:application/vnd.docker.distribution.manifest.v2+json"

  for r in $REGISTRY_HOST; do
    echo "[$r/$FREPO]"
    TAGS=$(curl --netrc-file $REGISTRY_AUTH -s -k -L $r/v2/$FREPO/tags/list|jq|grep -E '\.[0-9]{10}'|xargs -L1|
      sed 's/,$//' |awk -F. '{print $NF,$0}'|sed 's/^20//'|sort -nr|cut -f2- -d' '|sed "1,${DELETE_REG_KEEP}d"|sort -n)
    for TAG in $TAGS; do
      DCD=$(curl --netrc-file $REGISTRY_AUTH -s -I -k $H $r/v2/$FREPO/manifests/$TAG|
        grep -i docker-content-digest|awk '{print $2}' | tr -d "\t\r\n")
      if [ "$DCD" != "" ]; then
        echo "# TAG=$TAG"
        if [ $EVAL -ne 0 ]; then
          echo | xargs -L1 -t curl --netrc-file $REGISTRY_AUTH -k $H -X DELETE $r/v2/$FREPO/manifests/$DCD
        fi
      fi
    done
  done
fi

#
# stage: IMAGE-PULL
#
if (( PULL != 0 )); then
  (( s != 0 )) && echo; (( ++s ))
  echo "$ID: stage: IMAGE-PULL"

  set -ex
  docker $DEBUG_OPTS image pull $I
  { set +ex; } 2>/dev/null
fi

#
# stage: IMAGE-CHAIN
#
if (( CHAIN != 0 )); then
  (( s != 0 )) && echo; (( ++s ))
  echo "$ID: stage: IMAGE-CHAIN"

  echo "ManifestType    $(podman image inspect --format '{{ .ManifestType }}' $I)"

  docker image history $I | grep info.cdev > /dev/null 2>&1

  if [ $? -eq 0 ]; then
    docker image history --format "table {{printf \"%.1000s\" .CreatedBy}}" --no-trunc $I | \
      grep info.cdev | \
      awk -FLABEL '{print $2}' | \
      xargs -L1 | \
      sed 's/^.*info.cdev=//' | \
      xargs -L1 | sed 's/,/ /g' | \
      column -t
  else
    docker image history --format "table {{printf \"%.1000s\" .CreatedBy}}" --no-trunc $I | \
      grep ENV | \
      grep INFO_DATE | \
      awk -FENV '{print $2}' | \
      xargs -L1 | \
      sed 's/INFO_//g' | \
      sed 's/DATE=//g' | \
      column -t
  fi

  true
fi

#
# stage: APP-INIT
#
if (( AINIT == 1 )); then
  (( s != 0 )) && echo; (( ++s ))
  echo "$ID: stage: APP-INIT (EVAL=$EVAL)"

  for cmd in "${INIT[@]}"; do
    if [ $EVAL -eq 0 ]; then
      echo $cmd
    else
      set -ex
      eval $cmd
      { set +ex; } 2>/dev/null
    fi
  done
fi

#
# stage: APP-RUN
#
if (( RUN == 1 )); then
  (( s != 0 )) && echo; (( ++s ))
  echo "$ID: stage: APP-RUN"

  if [ "$WDIR" != "" ]; then
    set -ex
    cd $WDIR
    { set +ex; } 2>/dev/null
  fi

  AL=$(echo $ARGS $ARGS2)

  set -ex
  docker $DEBUG_OPTS container run $RUN_FG "${OPTS[@]}" "${OPTS2[@]}" --name $A $I $AL
  { set +ex; } 2>/dev/null
fi

#
# stage: EXEC
#
if (( EXEC == 1 )); then
  (( s != 0 )) && echo; (( ++s ))
  echo "$ID: stage: EXEC"

  if [ "$WDIR" != "" ]; then
    set -ex
    cd $WDIR
    { set +ex; } 2>/dev/null
  fi

  if [[ $COMM == *cman-exec.sh ]]; then
    if [ "$ARGS" = "" -a "$ARGS2" = "" ]; then
      set -x
      docker $DEBUG_OPTS container exec -ti $A bash -l
      { set +ex; } 2>/dev/null
    else
      if [ "$ARGS2" != "" ]; then
        AL=( "$ARGS $ARGS2" )
      else
        AL=( "$ARGS" )
      fi
      set -x
      docker $DEBUG_OPTS container exec -ti $A bash -l -c "${AL[@]}"
      { set +ex; } 2>/dev/null
    fi
  else
    if [ "$ARGS2" = "" ]; then
      set -x
      docker $DEBUG_OPTS container exec -ti $A bash -l
      { set +ex; } 2>/dev/null
    else
      AL=( "$ARGS2" )
      set -x
      docker $DEBUG_OPTS container exec -ti $A bash -l -c "${AL[@]}"
      { set +ex; } 2>/dev/null
    fi
  fi
fi

#
# stage: APP-DELETE
#
if (( DELETE == 1 )); then
  (( s != 0 )) && echo; (( ++s ))
  echo "$ID: stage: APP-DELETE"

  set -ex
  docker $DEBUG_OPTS container stop $A
  docker $DEBUG_OPTS container rm $A
  { set +ex; } 2>/dev/null
fi

#
# stage: APP-DELETE-UNIT
#
if (( DELETE_UNIT == 1 )); then
  (( s != 0 )) && echo; (( ++s ))
  echo "$ID: stage: APP-DELETE-UNIT"

  set -ex
  cd /etc/systemd/system
  if [ -f container-$A.service ]; then
    systemctl disable --now container-$A.service
    rm -fv container-$A.service
    systemctl daemon-reload
    systemctl reset-failed container-$A.service || true
  fi
  { set +ex; } 2>/dev/null
fi

#
# stage: APP-DELETE-PCMK
#
if (( DELETE_PCMK == 1 )); then
  (( s != 0 )) && echo; (( ++s ))
  echo "$ID: stage: APP-DELETE-PCMK"

  if crm_resource -l 2>&1|grep -q ^$A$; then
    set -ex
    pcs resource delete $A
    { set +ex; } 2>/dev/null
  else
    echo "$ID: I: no pacemaker resource: $A"
  fi
fi

#
# stage: APP-CREATE
#
if (( CREATE == 1 )); then
  (( s != 0 )) && echo; (( ++s ))
  echo "$ID: stage: APP-CREATE"

  if [ $(type -t crm_resource) ]; then
    if crm_resource -l 2>&1|grep -q ^$A$; then
      echo "$ID: E: pacemaker resource exists: $A"
      exit 1
    fi
  fi

  if ! docker container inspect $A > /dev/null 2>&1; then
    set -ex
    docker $DEBUG_OPTS container run $RUN_BG "${OPTS[@]}" --name $A $I $ARGS ${@:2}
    { set +ex; } 2>/dev/null
  else
    echo "$ID: I: container exists: $A"
  fi
fi

#
# stage: APP-CREATE-UNIT
#
if (( CREATE_UNIT == 1 )); then
  (( s != 0 )) && echo; (( ++s ))
  echo "$ID: stage: APP-CREATE-UNIT"

  if [ $(type -t crm_resource) ]; then
    if crm_resource -l 2>&1|grep -q ^$A$; then
      echo "$ID: E: pacemaker resource exists: $A"
      exit 1
    fi
  fi

  if [ ! -f /etc/systemd/system/container-$A.service ]; then
    set -ex
    cd /etc/systemd/system
    podman generate systemd --new --name $A -f
    systemctl daemon-reload
    systemctl enable --now container-$A.service
    { set +ex; } 2>/dev/null
  else
    echo "$ID: I: systemd unit exists: container-$A.service"
  fi
fi

#
# stage: APP-CREATE-PCMK
#
if (( CREATE_PCMK == 1 )); then
  (( s != 0 )) && echo; (( ++s ))
  echo "$ID: stage: APP-CREATE-PCMK"

  if [ -f /etc/systemd/system/container-$A.service ]; then
    echo "$ID: E: systemd unit exists: container-$A.service"
    exit 1
  fi

  if [ "$OPTS" != "" ]; then
    str="${OPTS[@]}"
    run_opts=( run_opts="$str" )
  else
    run_opts=()
  fi

  if [ "$ARGS" != "" ]; then
    run_cmd=( run_cmd="$ARGS" )
  else
    run_cmd=()
  fi

  set -ex
  pcs resource create $A \
    $PCMK_TYPE \
    $PCMK_ATTR \
    "${run_opts[@]}" \
    "${run_cmd[@]}" \
    $PCMK_BASE \
    $PCMK_OPTS
  { set +ex; } 2>/dev/null
fi

#
# stage: APP-RESTART
#
if (( RESTART == 1 )); then
  (( s != 0 )) && echo; (( ++s ))
  echo "$ID: stage: APP-RESTART"

  set -ex
  docker $DEBUG_OPTS container stop --wait 30 $A
  docker $DEBUG_OPTS container start $A
  { set +ex; } 2>/dev/null
fi

#
# stage: APP-RESTART-UNIT
#
if (( RESTART_UNIT == 1 )); then
  (( s != 0 )) && echo; (( ++s ))
  echo "$ID: stage: APP-RESTART-UNIT"

  set -ex
  cd /etc/systemd/system
  if [ -f container-$A.service ]; then
    systemctl stop container-$A.service
    systemctl start container-$A.service
  fi
  { set +ex; } 2>/dev/null
fi

#
# stage: APP-RESTART-PCMK
#
if (( RESTART_PCMK == 1 )); then
  (( s != 0 )) && echo; (( ++s ))
  echo "$ID: stage: APP-RESTART-PCMK"

  set -ex
  pcs resource restart $A
  { set +ex; } 2>/dev/null
fi

#
# stage: APP-LIST
#
if (( ALIST == 1 )); then
  (( s != 0 )) && echo; (( ++s ))
  echo "$ID: stage: APP-LIST (re: $ALIST_RE)"

  set -ex
  docker $DEBUG_OPTS container ls -a -f name="$ALIST_RE"
  { set +ex; } 2>/dev/null
fi

#
# stage: APP-STATS
#
if (( ASTATS == 1 )); then
  (( s != 0 )) && echo; (( ++s ))
  echo "$ID: stage: APP-STATS"

  if [[ $A == cman ]]; then
    set -ex
    docker container stats --no-stream ${PODMAN:+--no-reset}
    { set +ex; } 2>/dev/null
  else
    set -ex
    docker container stats --no-stream ${PODMAN:+--no-reset} $A
    { set +ex; } 2>/dev/null
  fi
fi

#
# stage: APP-HISTORY
#
if (( AHISTORY == 1 )); then
  (( s != 0 )) && echo; (( ++s ))
  echo "$ID: stage: APP-HISTORY"

  set -ex
  docker $DEBUG_OPTS container ls -a --filter name=$A
  { set +ex; } 2>/dev/null
fi

#
# stage: APP-IMAGE
#
if (( AIMAGE == 1 )); then
  (( s != 0 )) && echo; (( ++s ))
  echo "$ID: stage: APP-IMAGE (glob: *$AIMAGE_RE*)"

  if [[ -d $EDIR ]]; then
    EL="$(echo $EDIR/*$AIMAGE_RE*)"
  fi
  if [[ -d $EDIRP ]]; then
    ELP="$(echo $EDIRP/*$AIMAGE_RE*)"
  fi

  (
  echo App T Image Ver
  for f in $EL $ELP; do
    (
    if [ -f $f ]; then
      unset I
      unset V
      . $f

      if [ "$I" = "" ]; then
        if [ "$A" != "" ]; then
          I="[$A]"
        else
          I="-"
        fi
      fi

      [[ "$V" = "" ]] && V="-"

      if [[ "$f" =~ $EDIR ]]; then
        echo "$(basename $f) s $I $V"
      else
        echo "$(basename $f) p $I $V"
      fi
    fi
    )
  done
  ) 2>/dev/null | column -t
fi

#
# stage: APP-NOTE
#
if (( ANOTE == 1 )); then
  (( s != 0 )) && echo; (( ++s ))
  echo "$ID: stage: APP-NOTE"
  (
  echo App Note
  for f in $(ls -A $EDIR); do
    (
      unset NOTE
      . $EDIR/$f
      [[ "$NOTE" = "" ]] && NOTE="-"
      XNOTE=$(echo $NOTE|sed 's/ /__SPACE__/g')
      echo $(basename $f) $XNOTE
    )
  done
  ) | column -t | sed 's/__SPACE__/ /g'
fi

#
# stage: APP-TAGS
#
if (( ATAGS == 1 )); then
  (( s != 0 )) && echo; (( ++s ))
  echo "$ID: stage: APP-TAGS"

  (
  echo App Tags
  for f in $(ls -A $EDIR); do
    (
      unset TAGS
      . $EDIR/$f
      [[ "$TAGS" = "" ]] && TAGS="-"
      XTAGS=$(echo $TAGS|sed 's/ /__SPACE__/g')
      echo $(basename $f) $XTAGS
    )
  done
  ) | column -t | sed 's/__SPACE__/ /g'
fi

#
# stage: APP-LOG
#
if (( ALOG == 1 )); then
  (( s != 0 )) && echo; (( ++s ))
  echo "$ID: stage: APP-LOG"

  set -ex
  docker $DEBUG_OPTS container logs -f $A
  { set +ex; } 2>/dev/null
fi

#
# stage: APP-DIFF
#
if (( ADIFF == 1 )); then
  (( s != 0 )) && echo; (( ++s ))
  echo "$ID: stage: APP-DIFF"

  set -ex
  docker $DEBUG_OPTS container diff $A
  { set +ex; } 2>/dev/null
fi

#
# stage: UNIT-LIST
#
if (( ULIST == 1 )); then
  (( s != 0 )) && echo; (( ++s ))
  echo "$ID: stage: UNIT-LIST"

  set -ex
  systemctl list-units container-\*
  { set +ex; } 2>/dev/null
fi

#
# stage: UNIT-SHOW
#
if (( USHOW == 1 )); then
  (( s != 0 )) && echo; (( ++s ))
  echo "$ID: stage: UNIT-SHOW"

  set -ex
  systemctl cat container-$A.service --no-pager
  { set +ex; } 2>/dev/null
fi

#
# stage: UNIT-STATUS
#
if (( USTATUS == 1 )); then
  (( s != 0 )) && echo; (( ++s ))
  echo "$ID: stage: UNIT-STATUS"

  set -ex
  systemctl status container-$A.service --no-pager -l
  { set +ex; } 2>/dev/null
fi

#
# stage: PCMK-ENABLE
#
if (( PENABLE == 1 )); then
  (( s != 0 )) && echo; (( ++s ))
  echo "$ID: stage: PCMK-ENABLE"

  set -ex
  pcs resource enable $A
  pcs status wait 30
  { set +ex; } 2>/dev/null
fi

#
# stage: PCMK-DISABLE
#
if (( PDISABLE == 1 )); then
  (( s != 0 )) && echo; (( ++s ))
  echo "$ID: stage: PCMK-DISABLE"

  set -ex
  pcs resource disable $A
  pcs status wait 30
  { set +ex; } 2>/dev/null
fi

#
# stage: PCMK-LIST
#
if (( PLIST == 1 )); then
  (( s != 0 )) && echo; (( ++s ))
  echo "$ID: stage: PCMK-LIST"

  set -ex
  pcs resource | column -t
  { set +ex; } 2>/dev/null
fi

#
# stage: PCMK-SHOW
#
if (( PSHOW == 1 )); then
  (( s != 0 )) && echo; (( ++s ))
  echo "$ID: stage: PCMK-SHOW"

  set -ex
  pcs resource config $A
  { set +ex; } 2>/dev/null
fi

#
# stage: PCMK-STATUS
#
if (( PSTATUS == 1 )); then
  (( s != 0 )) && echo; (( ++s ))
  echo "$ID: stage: PCMK-STATUS"

  set -ex
  crm_resource --why --resource $A
  { set +ex; } 2>/dev/null
fi

#
# stage: ENV-LIST
#
if (( ELIST == 1 )); then
  (( s != 0 )) && echo; (( ++s ))
  echo "$ID: stage: ENV-LIST"

  if [ -d $EDIR ]; then
    set -ex
    ls -log $EDIR/
    { set +ex; } 2>/dev/null
  fi
fi

#
# stage: ENV-SHOW
#
if (( ESHOW == 1 )); then
  (( s != 0 )) && echo; (( ++s ))
  echo "$ID: stage: ENV-SHOW (re: *$ESHOW_RE*)"

  if [ "$A" != "cman" -a  "$ESHOW_RE" = "" ]; then
    if [ ! -f $EDIR/$A ]; then
      echo "$ID: E: file not found: $EDIR/$A"
    else
      set -ex
      cat $EDIR/$A
      { set +ex; } 2>/dev/null
    fi
  else
    for f in $EDIR/*$ESHOW_RE*; do
      if [ -f $f ]; then
        set -ex
        cat $f  2>&1
        { set +ex; } 2>/dev/null
        echo
      fi
    done
  fi
fi

#
# stage: ENV-EDIT
#
if (( EEDIT == 1 )); then
  (( s != 0 )) && echo; (( ++s ))
  echo "$ID: stage: ENV-EDIT"

  if [[ ! -d $EDIR ]]; then
    echo "$ID: E: directory not found: $EDIR"
  else
    if [[ -n $EDITOR ]]; then
      set -ex
      $EDITOR $EDIR/$A
      { set +ex; } 2>/dev/null
    else
      set -ex
      vi $EDIR/$A
      { set +ex; } 2>/dev/null
    fi
  fi
fi

#
# stage: ENV-EDIT-TEMPLATE
#
if (( EEDIT_TEMPLATE == 1 )); then
  (( s != 0 )) && echo; (( ++s ))
  echo "$ID: stage: ENV-EDIT-TEMPLATE"

  if [[ ! -d $EDIR ]]; then
    echo "$ID E: directory not found: $EDIR"
  else
    if [[ ! -f $EDIR/$A ]]; then
      echo "$ID I: create file: $EDIR/$A"
      echo "$ETEMPLATE" > $EDIR/$A
    else
      echo "$ID I: file exists: $EDIR/$A"
    fi
    set -ex
    vi $EDIR/$A
    { set +ex; } 2>/dev/null
  fi
fi

#
# stage: BACKUP
#
if (( BACKUP != 0 )); then
  (( s != 0 )) && echo; (( ++s ))
  echo "$ID: stage: BACKUP"

  if [[ ! -d $DDIR ]]; then
    set -x
    mkdir -pv $DDIR
    { set +x; } 2>/dev/null
  fi

  F=$DDIR/cman-$(hostname -s)-$(date "+%y%m%d%H%M").tar

  set -x
  cd /usr/local
  tar cf $F etc/cman* bin/cman*
  gzip -f $F
  { set +x; } 2>/dev/null
fi

#
# stage: BACKUP-LIST
#
if (( BACKUP_LIST != 0 )); then
  (( s != 0 )) && echo; (( ++s ))
  echo "$ID: stage: BACKUP-LIST"

  set -x
  tree --noreport -F -h -C -L 1 $DDIR
  { set +x; } 2>/dev/null
fi
