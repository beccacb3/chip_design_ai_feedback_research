# Testbench Refinement & Regression Mitigation Strategies

## Context & Observations
In preliminary multi-strategy experimental runs (E1 through E4 across 30 FIXME benchmark designs):
- **E1 (Monolithic Feedback)**: 5/30 acceptance (16.7%)
- **E2 (Requirement Groups)**: 7/30 acceptance (23.3%)
- **E3 (Req Code Coverage)**: 6/30 acceptance (20.0%)
- **E4 (Req Functional Coverage)**: 5/30 acceptance (16.7%)

Counter-intuitively, fine-grained localized feedback (E3/E4) led to a **drop** in final acceptance relative to E2. When models are forced through multiple iterative repair turns to cover missing statement lines or obscure functional coverpoints, they frequently suffer from **regression oscillations**—breaking previously passing assertions or introducing syntax errors before exhausting refinement iterations.

---

## Refinement Architecture (Future Considerations)

### 1. Test Case Isolation (Modular Test Suites)
* **Problem**: The current loop prompts the model to regenerate the entire `testbench.sv` file. While only failing requirement groups receive feedback, the model edits the whole file and inadvertently modifies or deletes passing test code.
* **Solution**: 
  - Structure testbenches modularly (e.g. isolated SV tasks/classes per requirement: `test_REQ_RESET()`, `test_REQ_ENABLE()`).
  - Lock in verified passing test tasks and prompt the agent only to patch or generate the specific failing task block, stitching them together deterministically.

### 2. Multi-Stage Incremental Refinement vs. All-At-Once
* **Stage 1 (Syntax & Elaboration)**: Guarantee compile clean.
* **Stage 2 (Basic Functional Acceptance)**: Ensure DUT passes without false-positive `$fatal` on golden RTL.
* **Stage 3 (Statement Coverage)**: Expand stimulus to hit unreached RTL lines.
* **Stage 4 (Functional Coverage & Edge Cases)**: Add targeted corner-case transactions to satisfy coverpoints.
* **Ablation Comparison**: Compare strict sequential staged gates vs. joint all-at-once feedback.

### 3. Repair Filtering & Passing Group Safeguards
* **Current Behavior**: The loop skips passing requirement groups (`if is_requirement_passing: continue`) and only issues feedback for failing groups.
* **Gap**: The prompt does not provide regression constraints or diff-based edits.
* **Enhancement**: Feed passing assertions as immutable constraints in the repair prompt (e.g. *"The following requirement checks are already passing and MUST NOT be removed or altered: [...]"*), or employ AST-level AST replacement / diff patching.

### 4. Context History Degradation & Prompt Sanitization
* **Problem**: Accumulating raw multi-turn code and verbose compiler/simulator traces degrades the LLM's attention and increases context cost.
* **Solution**:
  - Bound history to the original specification + latest testbench snapshot.
  - Summarize simulation errors into compact canonical diagnostics rather than dumping raw logs.
  - Pin the exact DUT module header and ports to prevent interface hallucination.
