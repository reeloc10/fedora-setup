# File: sim_verilog.zsh
# SPDX-License-Identifier: Apache-2.0
# Copyright 2026 reeloc10

emulate -L zsh
set -euo pipefail

SYSROOT_BIN="/sysroot/usr/bin"
YOSYS="${SYSROOT_BIN}/yosys"
IVERILOG="${SYSROOT_BIN}/iverilog"
VVP="${SYSROOT_BIN}/vvp"

TOP_MODULE="${TOP_MODULE:-up_counter}"
PARAM_NAME="${PARAM_NAME:-WIDTH}"
WIDTH="${WIDTH:-4}"
OUT_DIR="${OUT_DIR:-.}"

typeset -a DUT_SV_FILES=(
  "up_counter.sv"
)

typeset -a TB_SV_FILES=(
  "tb_up_counter.sv"
)

mkdir -p "$OUT_DIR"

DUT_V="${OUT_DIR}/${TOP_MODULE}_w${WIDTH}_lowered.v"
LOWERED_TOP="${TOP_MODULE}_lowered_w${WIDTH}"
LOWERED_RENAMED_V="/tmp/${LOWERED_TOP}.v"
SHIM_V="/tmp/${TOP_MODULE}_param_shim_w${WIDTH}.v"
FIRST_TB="${TB_SV_FILES[1]}"
VCD_FILE="${OUT_DIR}/${FIRST_TB:t:r}_w${WIDTH}.vcd"
SIM_VVP="${OUT_DIR}/sim_w${WIDTH}.vvp"

typeset -a YOSYS_READ_CMDS=()
for dut_sv in "${DUT_SV_FILES[@]}"; do
  YOSYS_READ_CMDS+=("read_verilog -sv ${dut_sv}")
done

# 1. Lower DUT with PARAM_NAME baked in via Yosys hierarchy.
"$YOSYS" -p "${(j:; :)YOSYS_READ_CMDS}; hierarchy -check -top ${TOP_MODULE} -chparam ${PARAM_NAME} ${WIDTH}; proc; opt; write_verilog -noattr ${DUT_V}"

# 2. Verify lowered netlist has a non-empty module header and matches expected width.
grep -Eq "^[[:space:]]*module[[:space:]]+${TOP_MODULE}[[:space:]]*[(;]" "$DUT_V" || {
  echo "error: lowered module ${TOP_MODULE} not found in ${DUT_V}" >&2
  exit 1
}

EXPECTED_MSB=$((WIDTH - 1))
if [[ "$TOP_MODULE" == "up_counter" ]]; then
  grep -Eq "output[[:space:]]+\\[${EXPECTED_MSB}:0\\][[:space:]]+count_o[[:space:]]*;" "$DUT_V" || {
    echo "error: ${DUT_V} does not match expected width ${WIDTH} (count_o[${EXPECTED_MSB}:0])" >&2
    exit 1
  }
fi

# 3. Rewrite only the module header in /tmp so the shim can own TOP_MODULE.
sed -E "s/^([[:space:]]*module[[:space:]]+)${TOP_MODULE}([[:space:]]*[(;])/\\1${LOWERED_TOP}\\2/" "$DUT_V" > "$LOWERED_RENAMED_V"

# 4. Generate a generic parameter shim from the lowered module's port declarations.
awk -v top="$TOP_MODULE" -v lowered="$LOWERED_TOP" -v param="$PARAM_NAME" -v width="$WIDTH" '
  function ltrim(s) { sub(/^[[:space:]]+/, "", s); return s }
  function rtrim(s) { sub(/[[:space:]]+$/, "", s); return s }
  function trim(s)  { return rtrim(ltrim(s)) }
  {
    line = $0
    sub(/\/\/.*$/, "", line)
    line = trim(line)
    if (line == "" || line ~ /^module[[:space:]]+/ || line ~ /^(wire|reg|logic)[[:space:]]+/) next
    sub(/;[[:space:]]*$/, "", line)
    line = trim(line)

    if (line ~ /^(input|output|inout)[[:space:]]+/) {
      dir = line
      sub(/[[:space:]].*$/, "", dir)
      rest = line
      sub(/^(input|output|inout)[[:space:]]+/, "", rest)
      rest = trim(rest)

      # Optional net/var keyword emitted by Yosys before range or name
      sub(/^(wire|reg|logic)[[:space:]]+/, "", rest)
      rest = trim(rest)

      has_range = 0
      if (rest ~ /^\[[^]]+\]/) {
        has_range = 1
        sub(/^\[[^]]+\][[:space:]]*/, "", rest)
        rest = trim(rest)
      }

      pname = rest
      if (pname !~ /^[A-Za-z_][A-Za-z0-9_]*$/) {
        printf "error: unexpected port declaration: %s\n", line > "/dev/stderr"
        exit 2
      }

      n++
      names[n] = pname
      if (has_range) {
        decls[n] = sprintf("  %s wire [%s-1:0] %s", dir, param, pname)
      } else {
        decls[n] = sprintf("  %s wire %s", dir, pname)
      }
    }
  }
  END {
    if (n == 0) exit 1
    printf "module %s #(\n  parameter %s = %s\n) (\n", top, param, width
    for (i = 1; i <= n; i++) {
      printf "%s%s\n", decls[i], (i < n ? "," : "")
    }
    printf ");\n  %s u_lowered (\n", lowered
    for (i = 1; i <= n; i++) {
      printf "    .%s(%s)%s\n", names[i], names[i], (i < n ? "," : "")
    }
    printf "  );\nendmodule\n"
  }
' "$DUT_V" > "$SHIM_V" || {
  echo "error: failed to parse ports from ${DUT_V} for shim generation" >&2
  exit 1
}

# 5. Compile renamed lowered netlist + param shim + TB to .vvp.
"$IVERILOG" -v -g2005 \
  -DVCD_FILE="\"${VCD_FILE}\"" \
  -o "$SIM_VVP" \
  "$LOWERED_RENAMED_V" \
  "$SHIM_V" \
  "${TB_SV_FILES[@]}"

# 6. Run simulation to produce VCD.
"$VVP" -v "$SIM_VVP"
