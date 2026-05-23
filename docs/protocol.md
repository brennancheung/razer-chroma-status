# Razer Thunderbolt 4 Dock Chroma protocol notes

This project targets the RGB HID device inside the dock:

- Device: Razer Thunderbolt 4 Dock Chroma
- VID:PID: `1532:0F21`
- Matrix: `1 x 12` LEDs

The separate `1532:122E` Thunderbolt 4 Dock device is the dock function device, not the RGB controller.

## Transport

USB HID control transfers.

Send report:

- `bmRequestType = 0x21` (`USB_TYPE_CLASS | USB_RECIP_INTERFACE | USB_DIR_OUT`)
- `bRequest = 0x09` (`HID_REQ_SET_REPORT`)
- `wValue = 0x0300`
- `wIndex = 0`
- `wLength = 0x5A` / 90 bytes

Read response:

- `bmRequestType = 0xA1` (`USB_TYPE_CLASS | USB_RECIP_INTERFACE | USB_DIR_IN`)
- `bRequest = 0x01` (`HID_REQ_GET_REPORT`)
- `wValue = 0x0300`
- `wIndex = 0`
- `wLength = 0x5A` / 90 bytes

The dock needs a short delay between set/read. OpenRazer uses about 31ms for newer devices; this project does the same.

## Report layout

```text
0      status
1      transaction_id
2..3   remaining_packets
4      protocol_type
5      data_size
6      command_class
7      command_id
8..87  arguments[80]
88     crc
89     reserved
```

For this dock, `transaction_id = 0x1F`.

CRC is XOR of bytes `2..87`, stored at byte `88`.

## Commands used here

### Static RGB

```text
class = 0x0F
cmd   = 0x02
args  = 01 00 01 00 00 01 RR GG BB
```

Example: static deep purple `#300070`:

```text
00 1f 00 00 00 09 0f 02 01 00 01 00 00 01 30 00 70 ... crc 5a 00
```

### Brightness

```text
class = 0x0F
cmd   = 0x04
args  = 01 00 BR
```

`BR` is `0..255`. The CLI accepts `0..100` as percent and converts it.

### Off / none

```text
class = 0x0F
cmd   = 0x02
args  = 01 00 00 00 00 00
```

### Breathing (single color)

Pulses a single color on and off.

```text
class = 0x0F
cmd   = 0x02
args  = 01 00 02 00 00 01 RR GG BB
```

### Breathing (dual color)

Alternates between two colors.

```text
class    = 0x0F
cmd      = 0x02
dataSize = 0x0C
args     = 01 00 02 00 00 02 R1 G1 B1 R2 G2 B2
```

### Breathing (random)

Fades through random colors.

```text
class = 0x0F
cmd   = 0x02
args  = 01 00 02 00 00 00
```

### Spectrum / cycling

Supported by the protocol but intentionally not exposed — too flashy for status indication.

```text
class = 0x0F
cmd   = 0x02
args  = 01 00 03 00 00 00
```

## Sources / credits

These notes are based on observed behavior plus existing open-source work:

- OpenRazer: <https://github.com/openrazer/openrazer>
- librazermacos: <https://github.com/1kc/librazermacos>
