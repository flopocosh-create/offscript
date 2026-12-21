# Automated test results

Run on this Linux environment with Godot 4.8. These are script results, not a Windows playtest.

| Test | Result |
| --- | --- |
| Gunplay body shot | Passed. 16.0 damage, expected 16.0 |
| Gunplay headshot | Passed. 29.6 damage, expected 29.6 |
| Shot through a wall | Passed. Hidden target took no damage |
| Reload refill | Passed |
| Reload interrupt with ammo remaining | Passed |
| Fire-rate gate | Passed |
| Duel smoke | Passed. 2 fighters, 200 health, 32 ammo |
| 6v6 spawn and move | Passed. 12 fighters, player moved 3.46 m |
| Square control | Passed. Team 0 scored 2 while holding the square and team 1 scored 0 |
| Settings persistence | Passed |
| Pleasantville rebuild retest | Gunplay, 6v6 spawn and move, square control, settings, and duel smoke all passed after the town art rebuild |
| Pleasantville cartoon-town retest | Gunplay, 6v6 spawn and move, square control, settings, and duel smoke all passed after the diner, theatre, factory, tunnel, statue, and water tower pass |
| Pleasantville dusk retest | Gunplay, 6v6 spawn and move, square control, settings, and duel smoke all passed after the dusk lighting, statue, diner, theatre blade, and brick pass. Team test moved 3.46 m. Square control scored 2 |
| Pleasantville street retest | Gunplay, 6v6 spawn and move, square control, settings, and duel smoke all passed after the statue, roof, tree, and lighting pass. Team test moved 3.46 m. Square control scored 2 |
| Pleasantville prop retest | Gunplay, 6v6 spawn and move, square control, settings, and duel smoke all passed after the truck, foliage, statue, street, and lighting pass. Team test moved 3.46 m. Square control scored 2 |
| Pleasantville street rebuild retest | Gunplay, 6v6 spawn and move, square control, settings, and duel smoke all passed after the dusk sky, lantern, diner, statue, and leaf-card pass. Team test moved 3.46 m. Square control scored 2 |
| LAN host/client | Host saw 2 fighters and the rival move. Client connected. The host script then exited, so the client reported the host had left. LAN combat was not verified |
| Rendered frame rate | A recorded 6v6 demo reported 21 FPS on this machine's llvmpipe software renderer. Headless team test reported 145 FPS, which is not a graphics benchmark |

The Windows executable was exported from this project. It was not launched on Windows.
Audio was generated, but this machine has no sound device, so the mix was not heard.
