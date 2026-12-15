# Where the game and the card text differ (found 15 December 2026)

Found while teaching the play-test bot 49 more cards. Each rule was checked by playing
scripted fights in the real game. Nathan's ruling is that the game is right and the card
text gets corrected, but each of these is his call, so nothing below has been changed
except the first two.

| Card | The card says | The game does |
|---|---|---|
| Medallion | +1 Block for each HP you are missing | 1 Block, plus 1 for each HP missing. **Text already corrected.** |
| Bloody Gauntlets | +1 Attack for each HP you are missing | 1 Attack, plus 1 for each HP missing. **Text already corrected.** |
| Paci-Fist | Usable when you hold no playable items that Attack | Also refuses when the Attack item you hold cannot be played right now (a Longbow with nothing across) |
| Lucky Nickel | Reads as a choice between two results | Flips a coin |
| Tesla Coil | Works when you are fully Blocking the monster | Works whenever the monster across would deal no damage, even with no Block against a monster with 0 Attack |
| Snitch | Gives monsters +2 | The Vampire never shows the +2. Read from the code, not seen in a fight: the Bandit loses it while you fight it |
| Commander | The other monsters get +2 | On a wheel of two, the other monster gets +4 |
| Minotaur | Reacts when you Block any attack | Only counts attacks that were Blocked in full |
| Fangs | The monster swings | It swings once only. Read from the code: it then leaves without its "when Defeated" ability |
| Poison Frog | 2 Poison for hitting it | The Poison arrives late, after its animation. Two Frogs hit by one Double Axe gave 2, not 4 |

## Three fights the bot and the game still disagree on

- Fangs' swing brings you to 0 HP while facing Anvil: the game stays in the fight at 0 HP
  until the next click.
- An item ends a fight, the next Spin lands on a monster that dies of Poison at once, and
  the Spin after lands on Bushido: Bushido swaps as if the item had been used on it.
- Arrow Head's own bleed brings you to 0 HP with a Dire Wolf on the wheel: the game leaves
  the wolf's Attack where it was (the fight is over), the bot sets it to 0 to match your HP.
  Harmless; found 2026-12-15.

All three look like small game bugs rather than card text problems.
