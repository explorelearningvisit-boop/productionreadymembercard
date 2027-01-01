# Swarm Task Report: `stage5_typography_check`

- **Model:** `codex:gpt-6-luna`
- **When:** `2027-01-01T08:00:13Z` (`104.23s`)
- **Mode:** `read-only`
- **Purpose / Why:** Verify Stage 1-4 + 320dp KPI header/PayKPI/UpdatesBell spacing fixes in b313
- **Changed Files (0):** None (analysis/review only)

## Full Output

# b313 responsiveness and typography audit

**Scope:** `lib/widgets/dashboard_primitives.dart` and `lib/widgets/member_pass_widgets.dart`, with the dashboard’s text-scaling and KPI-row callers checked where needed.

**Verification status:** This is a source-level bounds audit. I did not capture a Flutter render at 320/360/390dp or exercise 1.25–1.35× scaling on-device, so the findings below are based on widget constraints and code paths. The current app applies a combined text scale capped at **1.35×** in `lib/screens/member_dashboard_screen.dart:680–693`.

## Findings

| Area | Result | Finding |
|---|---|---|
| PayKPI value + Due | **Pass for horizontal containment; visual-size caveat** | The value and `Due` are kept together in one baseline row, then scaled down as a unit to fit the card. They should not overflow horizontally at the requested widths/scales, but their rendered size can shrink below the nominal font size. |
| Metric header labels | **Pass for horizontal containment; legibility caveat** | Header icon and label are in a one-line row inside a scale-down `FittedBox`. Long labels can become smaller on narrow tiles or with text scaling; there is no evidence here that all text remains comfortably legible at 320dp. |
| UpdatesBell vs MemberPassHeaderPill | **Fail: reserved clearance is insufficient** | The pass pill reserves 68dp compact / 78dp regular for the bell, while the bell’s icon, “Updates” label, padding, and border need more width. The two positioned widgets can overlap. |
| PromoGfx | **Pass by default inside its art slot; conditional containment under overrides** | The default image uses a bounded slot and `BoxFit.contain`. Studio overflow, scale, and offset overrides can expand or move the image; containment then depends on the selected clip settings. |

## PayKPI value and Due

`DashboardMetricTile.buildValueSection` creates the payment value and suffix as adjacent children in a baseline-aligned row. The value uses 17dp in compact mode or 21.5dp otherwise; `Due` uses 64% of that size, clamped to 9–22dp. See [`dashboard_primitives.dart:489–497`](/data/user/0/ai.antigem/files/home/projects/bad-gym/lib/widgets/dashboard_primitives.dart:489) and [`dashboard_primitives.dart:545–589`](/data/user/0/ai.antigem/files/home/projects/bad-gym/lib/widgets/dashboard_primitives.dart:545).

For the non-inline value layout, the row is centered inside a full-width box and wrapped in `FittedBox(fit: BoxFit.scaleDown)`, with horizontal inset of 4dp compact or 3dp regular. That makes the value and suffix shrink together when the available tile width is insufficient. See [`dashboard_primitives.dart:616–638`](/data/user/0/ai.antigem/files/home/projects/bad-gym/lib/widgets/dashboard_primitives.dart:616).

The dashboard supplies the Payment tile with the due amount and `valueSuffix: 'Due'` when payment is outstanding in [`member_dashboard_screen.dart:1158–1193`](/data/user/0/ai.antigem/files/home/projects/bad-gym/lib/screens/member_dashboard_screen.dart:1158). **Horizontal fit: pass by construction** at 320/360/390dp and 1.25–1.35×: the scale-down wrapper is explicitly responsible for fitting the full row. **Typography completeness: caveat.** This is not a guarantee of a minimum readable size: `FittedBox` can scale the pair down, and there is no minimum-scale threshold or alternate two-line layout in this path. I can’t claim the resulting size is readable at each viewport without a render.

## Metric header labels

`buildHeaderRow` uses a full-width container, then places the optional icon and label in a single-row `FittedBox` with `BoxFit.scaleDown`. The label is `maxLines: 1`, has `softWrap: false`, and uses ellipsis overflow. See [`dashboard_primitives.dart:351–420`](/data/user/0/ai.antigem/files/home/projects/bad-gym/lib/widgets/dashboard_primitives.dart:351).

The four metrics are placed side by side with `Expanded` children and 4dp gaps in [`member_dashboard_screen.dart:1090–1210`](/data/user/0/ai.antigem/files/home/projects/bad-gym/lib/screens/member_dashboard_screen.dart:1090). The content shell also applies narrow-width horizontal padding and caps its max width in [`member_dashboard_screen.dart:711–751`](/data/user/0/ai.antigem/files/home/projects/bad-gym/lib/screens/member_dashboard_screen.dart:711).

**Containment: pass.** The one-line header is scaled down to its tile width, so it is guarded against horizontal overflow. **Legibility: caveat.** The icon and text are scaled together, and text scaling increases the child’s intrinsic width before the `FittedBox` scales it back down. That means a 1.35× setting does not necessarily produce larger visible header text on the narrowest tiles; it can instead cause more shrinkage. `TextOverflow.ellipsis` is also present as a fallback, though the enclosing scale-down wrapper generally gets the first chance to fit the row.

## UpdatesBell and MemberPassHeaderPill clearance

In `GoldMemberPassFrame`, the bell is positioned at the right edge. The member-pass pill is positioned separately and reserves a fixed right inset when both are enabled: **68dp compact, 78dp regular**. See [`member_pass_widgets.dart:325–358`](/data/user/0/ai.antigem/files/home/projects/bad-gym/lib/widgets/member_pass_widgets.dart:325).

The bell’s labeled form includes the notification icon, a gap, the `Updates` text, horizontal padding, and a border. Its dimensions come from [`UpdatesBellBadge.build`, member_pass_widgets.dart:441–545](/data/user/0/ai.antigem/files/home/projects/bad-gym/lib/widgets/member_pass_widgets.dart:441): compact mode uses a 15.5dp icon, 5dp gap, 9.8dp label, and 8dp horizontal padding; regular mode uses 17.5dp, 6dp, 11.2dp, and 10dp respectively. The `MemberPassHeaderPill` itself also has a scale-down wrapper, but that wrapper only constrains the pass pill to its available region; it does not add clearance for the bell.

**Fail.** The fixed reservations are smaller than the bell’s expected natural width: the compact bell is roughly 70–75dp including label and border, and the regular bell is roughly 80–90dp. The pass pill’s reserved 68/78dp therefore allows a horizontal overlap in both modes. Since the pill is further left only when the bell is enabled, this is specifically a clearance issue between these two widgets, not a general pass-pill width issue. The current dashboard callsite sets both top pills false in [`member_dashboard_screen.dart:892–896`](/data/user/0/ai.antigem/files/home/projects/bad-gym/lib/screens/member_dashboard_screen.dart:892), so that callsite does not expose the collision; the reusable `GoldMemberPassFrame` configuration still permits it.

## PromoGfx containment

`PaymentShakerPromoBanner` derives `payClip` and per-edge clipping from `PromoGfx` / `Pay+Promo` overrides. By default, absent overflow overrides, `payClip` resolves true and the `Stack` and banner container use anti-aliased clipping. See [`member_pass_widgets.dart:4602–4625`](/data/user/0/ai.antigem/files/home/projects/bad-gym/lib/widgets/member_pass_widgets.dart:4602).

The default art slot is positioned at the right with width **64dp compact / 72dp regular**, top and bottom insets, and a resolved image using `BoxFit.contain`. See [`member_pass_widgets.dart:5660–5689`](/data/user/0/ai.antigem/files/home/projects/bad-gym/lib/widgets/member_pass_widgets.dart:5660). **Default containment: pass**—the image is fitted inside its assigned slot, and the parent clips it. The `BoxFit.contain` contract also preserves the image’s aspect ratio within that slot.

**Override containment: conditional.** If `PromoGfx` requests overflow (`clipContent == false`, positive z-layer, or above-content/unclipped extra images), the parent may use `Clip.none`; per-edge clipping can then clip selected sides, with the bottom defaulting to clipped for overflow. The final wrapper is in [`member_pass_widgets.dart:5713–5720`](/data/user/0/ai.antigem/files/home/projects/bad-gym/lib/widgets/member_pass_widgets.dart:5713). `graphicScale` and `graphicOffsetX/Y` also affect the slot’s size or placement. Thus, source confirms default containment, but arbitrary Studio override configurations are not guaranteed to contain the art.

## Overall

- **PayKPI value + Due:** horizontal fit **passes** through scale-down; minimum readable size at narrow width is **not established**.
- **Metric headers:** horizontal fit **passes** through scale-down; minimum visible type size is **not established**.
- **UpdatesBell / MemberPassHeaderPill:** clearance **fails** when both are enabled; fixed reservation is smaller than the bell’s expected width.
- **PromoGfx:** default containment **passes**; intentional overflow and Studio transform/clip overrides can change that result.

No rendered-device proof or text-scale widget test for these exact combinations is cited here.
