#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'HELP'
Usage: setup-linux-user.sh [--check | --apply] --workdir PATH --mount PATH
                           [--conda PATH] [--create-test-env [--env-name NAME]]
  --check            Inspect only (default).
  --apply            Create private directories below the existing workdir.
  --create-test-env  Opt in to the cu128 Conda environment and CUDA smoke test.
  --env-name         Test prefix directory name (default: gpu_test).
HELP
}

fail() {
  printf 'ERROR: %s\n' "$1" >&2
  exit 1
}

mode=''
work=''
mount=''
conda_root=/opt/anaconda3
env_name=''
create=0

while (($#)); do
  case "$1" in
    --help|-h) usage; exit 0 ;;
    --check|--apply)
      [[ -z $mode || $mode == "$1" ]] || fail 'Choose one execution mode.'
      mode=$1
      shift ;;
    --create-test-env) create=1; shift ;;
    --workdir|--mount|--conda|--env-name)
      (($# >= 2)) && [[ -n $2 && $2 != --* ]] || fail "Missing value for $1."
      case "$1" in
        --workdir) work=$2 ;;
        --mount) mount=$2 ;;
        --conda) conda_root=$2 ;;
        --env-name) env_name=$2 ;;
      esac
      shift 2 ;;
    *) fail 'Unknown argument. Use --help.' ;;
  esac
done

((!create)) || [[ $mode == --apply ]] || fail '--create-test-env requires --apply.'
[[ -z $env_name ]] || ((create)) || fail '--env-name requires --create-test-env.'
env_name=${env_name:-gpu_test}
[[ $env_name =~ ^[a-zA-Z0-9][a-zA-Z0-9_-]{0,63}$ ]] || fail 'Invalid test environment name.'
[[ $EUID -ne 0 ]] || fail 'Run as the owner of the personal workdir, without sudo.'
[[ $work == /* && $mount == /* && $conda_root == /* ]] || fail 'Supply absolute paths for workdir, mount and Conda.'

for tool in realpath findmnt mountpoint df; do
  command -v "$tool" >/dev/null || fail "Required tool unavailable: $tool."
done

work=$(realpath -e -- "$work" 2>/dev/null) || fail 'Workdir does not exist.'
mount=$(realpath -e -- "$mount" 2>/dev/null) || fail 'Mount directory does not exist.'
[[ -d $work && -d $mount && $mount != / && $work == "$mount/"* ]] ||
  fail 'Use an existing personal subdirectory of a dedicated mount.'
mountpoint -q -- "$mount" || fail 'The specified mount is not mounted.'
mount_id=$(findmnt --first-only --noheadings --output ID --target "$mount" 2>/dev/null) ||
  fail 'Cannot determine mount identity.'
[[ $mount_id =~ ^[[:space:]]*[0-9]+[[:space:]]*$ ]] || fail 'Invalid mount identity.'

on_expected_mount() {
  local actual
  actual=$(findmnt --first-only --noheadings --output ID --target "$1" 2>/dev/null) &&
    [[ $actual == "$mount_id" ]]
}

safe_directory() {
  [[ ! -L $1 && -d $1 && -O $1 && -w $1 && -x $1 ]] && on_expected_mount "$1"
}

safe_directory "$work" || fail 'Workdir must be owned, writable and on the specified mount.'
df -h --output=size,used,avail,pcent -- "$work" 2>/dev/null || fail 'Disk space check failed.'
if command -v nvidia-smi >/dev/null && nvidia-smi --query-gpu=name,driver_version,memory.total --format=csv,noheader 2>/dev/null; then
  printf 'NVIDIA driver query succeeded.\n'
else
  printf 'NVIDIA driver query unavailable. CUDA is unverified.\n'
fi

conda="$conda_root/bin/conda"
conda_available=0
if [[ -f $conda && -x $conda ]]; then
  conda_available=1
  printf 'Conda executable found.\n'
else
  printf 'Conda executable unavailable at the selected location.\n'
fi

directories=(datasets Research envs pkgs pip_cache)
check_directories() {
  local name path
  for name in "${directories[@]}"; do
    path="$work/$name"
    if [[ -e $path || -L $path ]]; then
      safe_directory "$path" || fail "Unsafe existing directory: $name."
    fi
  done
}

check_directories
if [[ $mode != --apply ]]; then
  printf 'Check complete. No files created.\n'
  exit 0
fi

command -v flock >/dev/null || fail 'Required tool unavailable: flock.'
if ((create)); then
  ((conda_available)) || fail 'Test environment creation requires a working Conda executable.'
  script_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)
  smoke="$script_dir/gpu-smoke-test.py"
  [[ -f $smoke ]] || fail 'Keep gpu-smoke-test.py beside this script.'
fi

# Lock the workdir itself to serialize this script's apply operations.
exec 9<"$work"
flock -n 9 || fail 'Workdir is locked by another setup, or the filesystem does not support flock.'
safe_directory "$work" || fail 'Workdir changed after preflight.'
check_directories
umask 077
for name in "${directories[@]}"; do
  path="$work/$name"
  if [[ ! -e $path && ! -L $path ]]; then
    mkdir -- "$path"
  fi
  safe_directory "$path" || fail "Unsafe directory: $name."
done
printf 'Personal directories are ready.\n'

if ((create)); then
  export CONDA_PKGS_DIRS="$work/pkgs" PIP_CACHE_DIR="$work/pip_cache"
  # Keep package tool output out of shared logs because configured indexes may carry credentials.
  prefix="$work/envs/$env_name"
  pending="$prefix/.gpu-workstation-pip-pending"
  if [[ ! -e $prefix && ! -L $prefix ]]; then
    printf 'Creating the Conda test prefix.\n'
    "$conda" create --prefix "$prefix" --yes --no-default-packages python=3.10 pip 9<&- >/dev/null 2>&1 ||
      fail 'Conda creation failed. Inspect the prefix privately, or retry with a new --env-name.'
    safe_directory "$prefix" || fail 'Unsafe Conda prefix after creation.'
    [[ ! -e $pending && ! -L $pending ]] || fail 'Unexpected install marker in new prefix.'
    (set -o noclobber; : > "$pending")
  fi

  safe_directory "$prefix" || fail 'Existing test prefix is unsafe.'
  python=$(realpath -e -- "$prefix/bin/python" 2>/dev/null) ||
    fail 'Existing prefix has no usable Python. Inspect it or choose a new --env-name.'
  [[ $python == "$prefix/"* && -f $python && -O $python && -x $python ]] && on_expected_mount "$python" ||
    fail 'The test Python must be owned by the current user and inside the prefix.'

  if [[ -e $pending || -L $pending ]]; then
    [[ ! -L $pending && -f $pending && -O $pending && ! -s $pending ]] || fail 'Unsafe install marker.'
    printf 'Installing the pinned cu128 wheels. This may take several minutes.\n'
    PIP_CONFIG_FILE=/dev/null "$python" -I -m pip --isolated --disable-pip-version-check install \
      --cache-dir "$PIP_CACHE_DIR" --no-input --timeout 120 --index-url https://download.pytorch.org/whl/cu128 \
      'torch==2.7.1+cu128' 'torchvision==0.22.1+cu128' 9<&- >/dev/null 2>&1 ||
      fail 'Wheel installation failed. Rerun this command to resume the pending package step.'
    rm -- "$pending"
  fi

  "$python" -I -c '
import sys
from importlib.metadata import version
sys.exit(0 if (sys.version_info[:2] == (3, 10)
    and version("torch") == "2.7.1+cu128"
    and version("torchvision") == "0.22.1+cu128") else 1)
' 9<&- >/dev/null 2>&1 || fail 'Existing prefix does not match the test versions. Choose a new --env-name.'
  "$python" -I "$smoke" 9<&-
fi
