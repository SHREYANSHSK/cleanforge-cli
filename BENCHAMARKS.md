# CleanForge CLI Benchmarks

Real-world benchmarks comparing two full Flutter Clean Architecture builds (**3 screens**, **2 features**, live [DummyJSON REST API](https://dummyjson.com)) generated with **`cleanforge_cli`**. The runs measure token consumption, IDE quota usage, and architectural and UI quality using the following configuration:

```yaml
architecture:
  state: cubit
  router: go_router
  http: dio
  serialization: dart3
  local_storage: shared_preferences
  error_handling: result
  lean_domain: false

ai:
  generate_rules: true
```

| Benchmark | App | IDE & Model | Quota Consumed | Output Tokens Saved | Architecture & UI Quality |
| :--- | :--- | :--- | :--- | ---: | :--- |
| **Run 1** | `shopforge_demo` | VS Code · Copilot **GPT-6 Luna** (Free Tier) | `93.5 / 200` · `100.2 / 200` | **`63.18%`** (`20,151` tokens) | Functional baseline |
| **Run 2** | `shopforge_demo2` | VS Code · Antigravity **Helium** (Medium) | `98%` · `68%` | **`75.8%`** (`27,505` tokens) | **Much more refined UI & folder structure** |

---

## Run 1 vs. Run 2 — Side-by-Side Hard Data

Both runs executed the same CleanForge lifecycle: `cleanforge create --preset production` → `cleanforge remove home --force` → `cleanforge feature auth` → `cleanforge feature products` → `cleanforge method products getProductById --return "Product" --params "int id" --http get --endpoint "/products/{id}"`.

| Metric | Run 1: Copilot GPT-6 Luna (`shopforge_demo`) | Run 2: Antigravity Helium Medium (`shopforge_demo2`) |
| :--- | ---: | ---: |
| **Total Dart Files** (`lib/` + `test/`) | `81` | `81` |
| **Files Generated at `0` LLM Tokens** | `58` (untouched) | `80` (`98.8%`) |
| **Files Manually Created / Edited by AI** | `23` edited | `1` created (`product_detail_page.dart`) |
| **Total Dart LOC** | `3,634` | `4,076` |
| **CleanForge-Generated LOC (`0` tokens)** | `2,391` (`65.8%`) | `3,056` (`75.0%`) |
| **AI-Written / Edited LOC** | `1,243` (`34.2%`) | `1,020` (`25.0%`) |
| **Total Codebase Tokens (`chars / 3.7`)** | `31,893` | `36,276` |
| **With CleanForge — Output Tokens** | **`11,742`** | **`8,771`** |
| **Without CleanForge — Output Tokens** | `31,893` | `36,276` |
| **Output Tokens Saved** | **`20,151` (`63.18%`)** | **`27,505` (`75.8%`)** |
| **Est. Input Context Re-Reads (without CLI)** | `31,850` (6 turns) | `~65,000` (multi-turn edits) |
| **Est. Retry / Fix Overhead (without CLI)** | `4,784` (`15%`) | `4,000–5,500` (`10–15%`) |
| **Wiring Error Rate (With CleanForge)** | **`0%`** | **`0%`** |
| **IDE Session Quota Reported** | `93.5 / 200`, `100.2 / 200` | `98%`, `68%` |

> **Key Takeaway:** Even though **Run 2 (`shopforge_demo2`)** produced a larger, more polished app (`4,076` LOC vs. `3,634` LOC), it consumed **25.3% fewer AI output tokens** (`8,771` vs. `11,742`) because **80 of 81 files** were scaffolded deterministically by CleanForge and Antigravity Helium respected the `SKILL.md` / `GEMINI.md` guardrails strictly.

---

## Qualitative Comparison: Copilot GPT-6 Luna vs. Antigravity Helium (Medium)

* **UI Polish:** The Helium Medium build (`shopforge_demo2`) delivered a noticeably more refined and consistent UI across `AuthPage`, `ProductsPage`, and `ProductDetailPage`, leveraging CleanForge's Material 3 light/dark theme tokens (`AppColors`, `AppSizes`, `AppGaps`, `AppTextStyles`, `AppStrings`, `AppIcons`).
* **Project Folder & Architecture Discipline:** Helium kept `45` core files (`2,115` LOC) completely untouched, routed network/storage cleanly through `DioClient` and `SecureStorageClient`, used `Log` instead of `print`, and placed the single new screen (`product_detail_page.dart`) cleanly inside `lib/features/products/presentation/pages/`.
* **Verification:** `dart analyze --fatal-infos` → `0` issues · `flutter test` → `6/6` passed.

---

## Layer-by-Layer Breakdown — Run 2 (`shopforge_demo2`)

| Scope | Files | Post-Scaffold LOC | Final LOC | Final Chars | Final Tokens | Net AI Tokens Added |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: |
| **Core (untouched CleanForge)** | `45` | `2,115` | `2,115` | `66,581` | `17,995` | **`0`** |
| **Shared Registries & Tokens** *(6 files)* | `6` | `114` | `222` | `8,593` | `2,322` | `701` |
| **`auth` Feature** | `14` | `360` | `692` | `23,387` | `6,321` | `2,946` |
| **`products` Feature** *(incl. `ProductDetailPage`)* | `16` | `467` | `1,047` | `35,659` | `9,638` | `5,123` |
| **Total** | **`81`** | **`3,056`** | **`4,076`** | **`134,220`** | **`36,276`** | **`8,771`** |

*Shared files updated:* `app_strings.dart`, `app_icons.dart`, `api_endpoints.dart`, `app_routes.dart`, `app_router.dart`, and `service_locator.dart`.

---

## Estimated API Output Token Cost Savings

Calculated from pure output-token savings (excluding input context re-read and retry overhead):

| Provider Tier | Est. Output Price (/ 1M) | Run 1 Saved (`20,151` tok) | Run 2 Saved (`27,505` tok) |
| :--- | ---: | ---: | ---: |
| **Claude Sonnet** | `$15.00` | `$0.302` (`63.18%`) | **`$0.413` (`75.8%`)** |
| **Gemini Pro** | `$10.00` | `$0.202` (`63.18%`) | **`$0.275` (`75.8%`)** |
| **GPT-class** | `$10.00` | `$0.202` (`63.18%`) | **`$0.275` (`75.8%`)** |

*On a 10–20 feature production app, these savings scale linearly to ~150k–300k output tokens saved per scaffolded app.*

---

## CleanForge Commands Executed & Timings

| Command | Duration (Run 2) | Result |
| :--- | ---: | :--- |
| `cleanforge create shopforge_demo2 ` | — | `65` starter files, `2,587` LOC (`22,636` tokens) |
| `cleanforge remove home --force` | `2.2s` | Removed starter `home` feature & scoped DI/route markers |
| `cleanforge feature auth` | `67.9s` | Scaffolded & wired `auth` vertical slice |
| `cleanforge feature products` | `14.7s` | Scaffolded & wired `products` vertical slice |
| `cleanforge method products getProductById --return "Product" --params "int id" --http get --endpoint "/products/{id}" --no-interactive` | `2.7s` | AST-injected across **9 files** cleanly |

---

## Measurement Methodology

* Every `.dart` file under `lib/` and `test/` was measured with a character counter using the standard Dart code tokenization heuristic: `tokens = characters / 3.7`.
* **Run 1 (`shopforge_demo`)** measured `cleanforge_cli` baseline LOC vs. total LOC of the 23 manually edited files (conservative estimate—unchanged lines inside edited files are counted as AI output).
* **Run 2 (`shopforge_demo2`)** measured exact repository checkpoints: starter (`22,636` tokens) → post-scaffold (`27,505` tokens, `0` LLM output) → final tested repo (`36,276` tokens), yielding **`8,771` net AI tokens**.
* **IDE Quota Values** (`93.5 / 200`, `100.2 / 200` for Copilot GPT-6 Luna; `98%`, `68%` for Antigravity Helium Medium) are reported directly from each IDE's session usage meter.

---

## Observations Captured for Future CleanForge Releases

1. **Singular vs. Plural Naming:** `cleanforge method products getProductById --return "Product"` generated singular `ProductEntity` / `ProductModel` while `cleanforge feature products` generated plural `ProductsEntity` / `ProductsModel` (resolved with `typedef` aliases).
2. **Constructor Injection in Generated Method Snippets:** `products_cubit.dart` initially emitted `sl<GetProductByIdUseCase>()`; switching to constructor injection keeps `mocktail` unit tests completely decoupled from global service-locator state.
3. **`.env` Key Alignment:** `dio_client.dart` reads `dotenv.env['BASE_URL']`, while the starter `.env` contained `API_BASE_URL=`; unifying on `BASE_URL` enables live requests immediately after `create`.