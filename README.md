# krewell patch

Made jul–nov 2026. Dedicated to Mila.

A bot conductor keeps picking sound modules at random (rotating sines, chaotic oscillators, grains, FM, additive synthesis) and fades between them. Sometimes it adds a second layer on top. Everything goes through chorus, saturation and reverb.

## Requirements

- [SuperCollider](https://supercollider.github.io/) 3.x

## Usage

1. Open `krewell.scd` in the SuperCollider IDE.
2. Run the blocks in order. To run one, click inside its `( )` and press **Cmd + Enter** (or select the whole block and press **Shift + Enter**).
3. To stop, run the last block. It fades everything out over 4 seconds.

![krewell](krewell_scope.png "XY scope in action")

```supercollider
//
//     ^ ^
//   <(O_o)>
//    ( . )
// ----"-"------>>
// jfuentesaguilar
```
