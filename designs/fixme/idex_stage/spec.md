### 1. Module Name

The name of this RTL module is `IDEX_Stage`.

### 2. Module Functions

The `IDEX_Stage` module serves as a critical component in the pipeline architecture of a processor, specifically situated between the Instruction Decode (ID) stage and the Execute (EX) stage. Its primary function is to facilitate the transfer of control and data signals from the ID stage to the EX stage, while also implementing stall and flush mechanisms to handle hazards and control flow changes efficiently. This module plays a pivotal role in ensuring the smooth operation of the pipeline by buffering important control signals and data, thereby allowing for synchronous operation across different pipeline stages.

### 3. Input and Output Port Descriptions

#### Input Ports:

- **clock**: Input clock signal for synchronous operation.
- **reset**: Active-high reset signal to initialize or reset the pipeline stage.
- **ID_Flush, ID_Stall, EX_Stall**: Control signals to manage pipeline stalls and flushes.
- **ID_Link through ID_M_CanErr**: A wide range of control signals originating from the ID stage, indicating various operations such as ALU operation codes, memory access requirements, and exception handling flags.
- **ID_Rs, ID_Rt**: Register specifiers used in the current instruction.
- **ID_WantRsByEX through ID_KernelMode**: Signals indicating register usage and special operation modes.
- **ID_RestartPC**: The program counter value to be used in case of a restart.
- **ID_ReadData1, ID_ReadData2**: Operand data for the ALU.
- **ID_SignExtImm**: The immediate value, sign-extended, to be used in immediate operations.

#### Output Ports:

- **EX_Link through EX_M_CanErr**: Corresponding control signals for the EX stage, mirroring the input signals with potential modifications due to stalls or flushes.
- **EX_Rs, EX_Rt**: Register specifiers forwarded to the EX stage.
- **EX_RestartPC**: The program counter value forwarded for potential restarts.
- **EX_ReadData1, EX_ReadData2**: Operand data forwarded to the ALU in the EX stage.
- **EX_SignExtImm**: The immediate value forwarded for immediate operations in the EX stage.
- **EX_LinkRegDst**: A derived signal indicating the destination register for link operations.
- **EX_Rd, EX_Shamt**: Extracted fields from the immediate value for specific instruction types.

### 4. Internal Working Principle

The `IDEX_Stage` module operates on the rising edge of the clock signal. Upon a reset signal, all internal registers and output signals are initialized to their default states, ensuring the pipeline stage is in a known state. The module then listens for changes in its input signals, specifically looking for instructions and control signals from the ID stage, and forwards them to the EX stage while applying any necessary modifications due to pipeline control mechanisms like stalls and flushes.

Stall and flush control signals (`ID_Stall`, `EX_Stall`, `ID_Flush`) play a crucial role in the module's operation. They dictate whether the current instruction should be paused, discarded, or allowed to proceed, effectively managing hazards and ensuring data integrity across the pipeline. For instance, in the case of a data hazard where the EX stage requires a value that is yet to be computed, the `EX_Stall` signal can be asserted to pause the pipeline until the necessary data is available.

The module also handles immediate values and sign extension, preparing them for use in the EX stage. It extracts specific fields from the immediate value, such as `EX_Rd` and `EX_Shamt`, for instructions that require them.

### 5. Implementation Logic Explanation

The `IDEX_Stage` module represents a crucial component within a pipelined processor architecture, specifically designed to handle the transition of instructions from the Instruction Decode (ID) stage to the Execution (EX) stage. This module is pivotal in ensuring that control signals, along with the necessary data for execution, are correctly propagated and modified based on the current state of the pipeline (e.g., stalls, flushes, or resets).

#### Combinational Logic:

- **Signal Extension and Selection**: The module extends a 17-bit immediate value to a 32-bit value based on its sign bit, demonstrating a simple yet essential form of data manipulation. Additionally, it employs combinational logic to determine the destination register for link operations (`EX_LinkRegDst`) and to extract specific fields (`EX_Rd`, `EX_Shamt`) from the sign-extended immediate value for further use in the execution stage.
- **Control Signal Generation**: The module generates control signals such as `EX_LinkRegDst` based on conditions like whether a link operation is requested (`EX_Link`) and whether the destination register is to be selected from a specific instruction field (`EX_RegDst`).

#### Sequential Logic:

- **Pipeline Register Updates**: At the heart of the module lies a series of flip-flops that are updated every clock cycle. These flip-flops store the state of various control signals and data necessary for the execution of instructions. The update logic is sensitive to the `clock` signal's positive edge and is influenced by the `reset`, `EX_Stall`, `ID_Stall`, and `ID_Flush` signals. The use of these control signals allows the module to correctly handle pipeline stalls, instruction flushes (e.g., due to branch mispredictions), and resets.
- **Stall and Flush Handling**: The module intelligently handles stalls and flushes by either maintaining the current state of control signals and data (in the case of a stall) or resetting them to a default state (in the case of a flush or reset). This ensures that the pipeline can effectively manage hazards and control flow changes without corrupting the execution of subsequent instructions.

### 6. Internally Defined Signal Descriptions

- **`EX_SignExtImm_pre`**: A 17-bit register that temporarily holds the sign-extended immediate value before it is fully extended to 32 bits. This intermediate representation is necessary for the logic that decides the final 32-bit extended immediate value used in the execution stage.
- **`EX_RegDst`**: A register that holds the state of the `ID_RegDst` signal, indicating whether the destination register for the current instruction is determined by the `rd` field (`1`) or the `rt` field (`0`). This signal is crucial for instructions where the destination register varies based on the instruction type.
- **`EX_LinkRegDst`**: A 2-bit signal derived from `EX_Link` and `EX_RegDst` that determines the destination register for link operations. The encoding is as follows: `2'b10` for link operations, `2'b01` if the `rd` field specifies the destination, and `2'b00` if the `rt` field specifies the destination. This signal simplifies the control logic in the execution stage by consolidating the decision into a single signal.

The `IDEX_Stage` module exemplifies the intricate design considerations necessary to manage the flow of instructions and data through a pipelined processor. By carefully handling control signals and data propagation through the use of both combinational and sequential logic, the module ensures that the processor can execute instructions efficiently while managing potential hazards and control flow changes.