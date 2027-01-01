# UltiFireworks — ca65 / ld65 (cc65), same toolchain family as UltiNode.
#   make          build build/ultifireworks.prg and, if c1541 is present, a .d64
#   make clean

CA65    := ca65
LD65    := ld65
C1541   := c1541

BUILD   := build
TARGET  := $(BUILD)/ultifireworks
CFG     := src/ultifireworks.cfg

SRCS    := src/main.s src/hw.s src/reu.s src/irq.s src/input.s \
           src/video.s src/bitmap.s src/ui.s src/firework.s src/disk.s
OBJS    := $(SRCS:src/%.s=$(BUILD)/%.o)

.PHONY: all clean disk

all: $(TARGET).prg disk

$(BUILD):
	mkdir -p $(BUILD)

$(BUILD)/%.o: src/%.s src/uf.inc | $(BUILD)
	$(CA65) -g -I src -o $@ $<

$(TARGET).prg: $(OBJS) $(CFG)
	$(LD65) -C $(CFG) -o $@ $(OBJS) -m $(TARGET).map -Ln $(TARGET).lbl

# Disk image is optional: the PRG is the runnable artifact. c1541 ships with VICE.
disk: $(TARGET).prg
	@if command -v $(C1541) >/dev/null 2>&1; then \
	  rm -f $(TARGET).d64; \
	  $(C1541) -format "ultifireworks,uf" d64 $(TARGET).d64 \
	    -write $(TARGET).prg ultifireworks >/dev/null && \
	  echo "built $(TARGET).d64"; \
	else \
	  echo "c1541 not found; skipped disk image"; \
	fi

clean:
	rm -rf $(BUILD)
