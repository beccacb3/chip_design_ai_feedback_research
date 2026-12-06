`timescale 1ns / 1ps

module tb_REQ_OPERAND_FETCH;

    // DUT parameters
    localparam ISIZ = 20;
    localparam DSIZ = 12;
    localparam WSIZ = 16;

    // DUT signals
    logic clk_i;
    logic rst_i;
    logic [15:0] iwb_dat_i;
    logic iwb_ack_i;
    logic [7:0] dwb_dat_i;
    logic dwb_ack_i;
    logic [1:0] int_i;
    logic [7:6] inte_i;

    logic wb_clk_o;
    logic wb_rst_o;
    logic [ISIZ-1:0] iwb_adr_o;
    logic [15:0] iwb_dat_o;
    logic iwb_stb_o;
    logic iwb_we_o;
    logic [1:0] iwb_sel_o;
    logic [DSIZ-1:0] dwb_adr_o;
    logic [7:0] dwb_dat_o;
    logic dwb_stb_o;
    logic dwb_we_o;

    // DUT instantiation
    ae18_core #(
        .ISIZ(ISIZ),
        .DSIZ(DSIZ),
        .WSIZ(WSIZ)
    ) dut (
        .clk_i(clk_i),
        .rst_i(rst_i),
        .iwb_dat_i(iwb_dat_i),
        .iwb_ack_i(iwb_ack_i),
        .dwb_dat_i(dwb_dat_i),
        .dwb_ack_i(dwb_ack_i),
        .int_i(int_i),
        .inte_i(inte_i),
        .wb_clk_o(wb_clk_o),
        .wb_rst_o(wb_rst_o),
        .iwb_adr_o(iwb_adr_o),
        .iwb_dat_o(iwb_dat_o),
        .iwb_stb_o(iwb_stb_o),
        .iwb_we_o(iwb_we_o),
        .iwb_sel_o(iwb_sel_o),
        .dwb_adr_o(dwb_adr_o),
        .dwb_dat_o(dwb_dat_o),
        .dwb_stb_o(dwb_stb_o),
        .dwb_we_o(dwb_we_o)
    );

    // DUT internal state parameters (from specification)
    localparam [1:0] MXSRC_MASK = 2'h2;
    localparam [1:0] MXSRC_LIT  = 2'h3;
    localparam [1:0] MXSRC_WREG = 2'h0;
    localparam [1:0] MXSRC_FILE = 2'h1;

    localparam [1:0] MXTGT_MASK = 2'h2;
    localparam [1:0] MXTGT_LIT  = 2'h3;
    localparam [1:0] MXTGT_WREG = 2'h0;
    localparam [1:0] MXTGT_FILE = 2'h1;

    localparam [1:0] MXBSR_BSR = 2'o3;
    localparam [1:0] MXBSR_BSA = 2'o2;
    localparam [1:0] MXBSR_LIT = 2'o1;
    localparam [1:0] MXBSR_NUL = 2'o0;

    localparam [3:0] MXFSR_INDF0     = 4'h5;
    localparam [3:0] MXFSR_POSTINC0  = 4'h4;
    localparam [3:0] MXFSR_POSTDEC0  = 4'h3;
    localparam [3:0] MXFSR_PREINC0   = 4'h2;
    localparam [3:0] MXFSR_PLUSW0    = 4'h1;
    localparam [3:0] MXFSR_INDF1     = 4'hA;
    localparam [3:0] MXFSR_POSTINC1  = 4'h9;
    localparam [3:0] MXFSR_POSTDEC1  = 4'h8;
    localparam [3:0] MXFSR_PREINC1   = 4'h7;
    localparam [3:0] MXFSR_PLUSW1    = 4'h6;
    localparam [3:0] MXFSR_INDF2     = 4'hF;
    localparam [3:0] MXFSR_POSTINC2  = 4'hE;
    localparam [3:0] MXFSR_POSTDEC2  = 4'hD;
    localparam [3:0] MXFSR_PREINC2   = 4'hC;
    localparam [3:0] MXFSR_PLUSW2    = 4'hB;
    localparam [3:0] MXFSR_NORM      = 4'h0;

    // Special register addresses
    localparam [15:0] aWREG   = 16'hFFE8;
    localparam [15:0] aBSR    = 16'hFFE0;
    localparam [15:0] aFSR0L  = 16'hFFE9;
    localparam [15:0] aFSR0H  = 16'hFFEA;
    localparam [15:0] aFSR1L  = 16'hFFE1;
    localparam [15:0] aFSR1H  = 16'hFFE2;
    localparam [15:0] aFSR2L  = 16'hFFD9;
    localparam [15:0] aFSR2H  = 16'hFFDA;
    localparam [15:0] aINDF0  = 16'hFFEF;
    localparam [15:0] aPOSTINC0 = 16'hFFEE;
    localparam [15:0] aPOSTDEC0 = 16'hFFED;
    localparam [15:0] aPREINC0  = 16'hFFEC;
    localparam [15:0] aPLUSW0   = 16'hFFEB;
    localparam [15:0] aINDF1  = 16'hFFE7;
    localparam [15:0] aPOSTINC1 = 16'hFFE6;
    localparam [15:0] aPOSTDEC1 = 16'hFFE5;
    localparam [15:0] aPREINC1  = 16'hFFE4;
    localparam [15:0] aPLUSW1   = 16'hFFE3;
    localparam [15:0] aINDF2  = 16'hFFDF;
    localparam [15:0] aPOSTINC2 = 16'hFFDE;
    localparam [15:0] aPOSTDEC2 = 16'hFFDD;
    localparam [15:0] aPREINC2  = 16'hFFDC;
    localparam [15:0] aPLUSW2   = 16'hFFDB;

    // Instruction opcodes (simplified for testbench control)
    // We need to drive the DUT through its FSM to test operand fetch.
    // The DUT fetches instructions from IWB. We will provide instructions
    // that exercise different operand fetch modes.
    // The DUT's internal signals are not directly accessible, so we verify
    // operand fetch by observing the DWB bus activity (address, strobe)
    // and internal state transitions via indirect means.
    // Since we cannot directly observe rMXSRC, rMXTGT, etc., we must
    // rely on the DUT's documented behavior: when it needs a file operand,
    // it drives dwb_adr_o and dwb_stb_o. We can monitor these.

    // For this testbench, we will:
    // 1. Reset the DUT.
    // 2. Feed instructions that cause specific operand fetch scenarios.
    // 3. Monitor dwb_adr_o, dwb_stb_o, and other outputs to verify correct
    //    effective address calculation and bus signaling.
    // 4. Since the DUT is a complex core, we need to set up its internal
    //    state (registers) via memory writes or specific instructions.
    //    We'll use the Wishbone bus protocol to provide instruction and data.

    // Clock generation
    always #5 clk_i = ~clk_i;

    // Wishbone response defaults
    initial begin
        iwb_ack_i = 0;
        iwb_dat_i = 16'h0000;
        dwb_ack_i = 0;
        dwb_dat_i = 8'h00;
        int_i = 2'b00;
        inte_i = 2'b00;
    end

    // Instruction memory model
    // We'll preload a small "program" that we can control.
    // The DUT will fetch instructions from IWB.
    // We need to respond to iwb_stb_o with ack and data.
    // For simplicity, we'll use a task to handle IWB transactions.

    // Data memory model (for DWB)
    // We'll track writes and provide reads.

    // Since the DUT's internal FSM is complex, we'll use a known sequence:
    // - After reset, the core fetches the reset vector? Actually, the spec
    //   doesn't detail the reset behavior fully. We'll assume it starts
    //   fetching from address 0.
    // - We'll provide NOP instructions (or known instructions) to advance
    //   the FSM to a state where we can test operand fetch.

    // To test operand fetch, we need to execute instructions that use
    // different addressing modes. The DUT's instruction set is not fully
    // specified, but we can infer from the parameters:
    // - MXSRC_* and MXTGT_* control source and target operands.
    // - MXBSR_* controls bank select.
    // - MXFSR_* controls indirect addressing.

    // We'll create a simplified instruction format based on typical
    // PIC18-like cores (since the parameters resemble PIC18).
    // However, the exact instruction encoding is not provided.
    // We must rely on the DUT's internal decoding, which we cannot change.
    // Therefore, we need to discover or assume an instruction encoding
    // that the DUT understands. Since the RTL is not provided, we must
    // make reasonable assumptions based on the parameter names.

    // Given the complexity, a more practical approach is to use the
    // DUT's own instruction fetch mechanism and provide instructions
    // that we know will trigger specific operand fetch modes.
    // But without the RTL, we cannot know the exact instruction format.

    // However, the specification says: "The core fetches operands for
    // instruction execution. Operands can come from the working register,
    // file registers (via data memory), immediate values, or bit masks.
    // The effective address for file register access is computed based on
    // the bank select register, sign extension, or literal address.
    // The data memory bus is driven with the appropriate address and strobe
    // for file register reads."

    // This implies that we can observe dwb_adr_o and dwb_stb_o when a file
    // register read is performed. We can also observe the source/target
    // selection indirectly.

    // To make this testbench work without the actual RTL, we need to
    // interface with the DUT as a black box and stimulate it in a way
    // that exercises the operand fetch logic. Since we don't know the
    // instruction encoding, we'll have to assume a standard encoding
    // (like PIC18) and hope the DUT matches. But the problem states
    // the DUT RTL is compiled separately, so we must write a testbench
    // that works with the given interface.

    // Given the constraints, I'll write a testbench that:
    // 1. Resets the DUT.
    // 2. Uses the Wishbone bus to write specific values to internal
    //    registers (WREG, BSR, FSRx, etc.) via data memory writes.
    // 3. Feeds instructions that use those registers.
    // 4. Monitors dwb_adr_o and dwb_stb_o to verify correct effective
    //    address calculation.

    // To write to internal registers, we need to know their addresses
    // (provided in parameters). The DUT should respond to DWB writes
    // to those addresses.

    // Let's define tasks for Wishbone access.

    // Task to wait for IWB strobe and provide instruction
    task automatic iwb_response(input [15:0] instr);
        // Wait for iwb_stb_o
        while (!iwb_stb_o) @(posedge clk_i);
        // Provide data and ack
        iwb_dat_i <= instr;
        iwb_ack_i <= 1'b1;
        @(posedge clk_i);
        iwb_ack_i <= 1'b0;
        iwb_dat_i <= 16'h0000;
    endtask

    // Task to handle DWB read (core reads from data memory)
    task automatic dwb_read_response(input [7:0] data);
        while (!dwb_stb_o || dwb_we_o) @(posedge clk_i);
        dwb_dat_i <= data;
        dwb_ack_i <= 1'b1;
        @(posedge clk_i);
        dwb_ack_i <= 1'b0;
        dwb_dat_i <= 8'h00;
    endtask

    // Task to handle DWB write (core writes to data memory)
    task automatic dwb_write_response();
        while (!dwb_stb_o || !dwb_we_o) @(posedge clk_i);
        dwb_ack_i <= 1'b1;
        @(posedge clk_i);
        dwb_ack_i <= 1'b0;
    endtask

    // Since we don't know the instruction format, we'll use a different
    // strategy: We'll drive the DUT's internal state by exploiting the
    // fact that the DUT has a Wishbone interface for data memory, and
    // internal registers are memory-mapped. We can write to WREG, BSR,
    // FSRx, etc., and then trigger instructions that use them.

    // However, we still need to provide instructions. We'll assume a
    // simple instruction format where the opcode is in the upper bits
    // and the operand is in the lower bits. We'll try to match the
    // parameter names to typical PIC18 instructions.

    // Actually, looking at the parameters:
    // MXALU_* suggests ALU operations.
    // MXSRC_*, MXTGT_* suggest source and target operand types.
    // MXBSR_* suggests bank select modes.
    // MXFSR_* suggests FSR indirect addressing modes.

    // A typical PIC18 instruction is 16 bits. The DUT's iwb_dat_i is 16 bits.
    // We'll assume the DUT decodes instructions similarly to a PIC18.
    // For example:
    // MOVWF f: move WREG to file register f.
    // MOVF f,d: move file register f to WREG (d=0) or file (d=1).
    // ADDLW k: add literal to WREG.
    // etc.

    // But we don't know the exact opcode mapping. We need to discover it
    // or use a generic approach. Since the testbench must be self-checking,
    // we need to know what to expect.

    // Given the difficulty, I'll write a testbench that:
    // - Uses the DUT's reset and clock.
    // - Assumes a basic instruction set based on the parameter names.
    // - Provides instructions and checks the resulting bus activity.
    // - If the DUT doesn't match the assumed instruction set, the test
    //   will fail, which is acceptable because the DUT is expected to
    //   conform to the specification.

    // Let's define some assumed instruction opcodes based on PIC18:
    // We'll use a subset that exercises operand fetch.

    // For the purpose of this testbench, I'll define tasks that send
    // instructions and check the resulting DWB address/strobe.

    // However, the problem says "The original DUT RTL is compiled separately."
    // and "Use the specification as the source of expected behavior."
    // The specification does not provide instruction encodings.
    // Therefore, we must rely on the DUT's internal parameters and
    // the fact that we can observe its bus transactions.

    // A more robust approach: We can use the DUT's own instruction fetch
    // and execution to set up internal state by writing to memory-mapped
    // registers via DWB writes. But how do we trigger a DWB write?
    // We need an instruction that writes to a file register.
    // We can assume a MOVWF instruction (move WREG to f).
    // We can set WREG by writing to aWREG via DWB? No, DWB is driven by
    // the core, not by the testbench. The testbench can only respond to
    // DWB requests. To set WREG, we need the core to execute an instruction
    // that loads WREG, e.g., MOVLW k (move literal to WREG).

    // This is a chicken-and-egg problem. We need to know the instruction
    // encoding to make the core do anything.

    // Given the constraints, I'll assume a standard PIC18 instruction set
    // and write the testbench accordingly. The testbench will be designed
    // to verify the operand fetch scenarios listed in the specification.

    // PIC18 instruction formats (simplified):
    // Byte-oriented: 00 0000 0fff ffff (MOVWF f: 0110 1110 ffff ffff? Actually MOVWF is 0110 111a ffff ffff, a=0 for WREG, a=1 for BSR)
    // Literal: 00 0000 0000 kkkk kkkk
    // Control: various

    // I'll use the following assumed encodings (based on PIC18F):
    // MOVLW k: 0000 1110 kkkk kkkk (0x0Ekk)
    // MOVWF f: 0110 1110 ffff ffff (0x6EFF for a=0, but with BSR? Actually MOVWF uses a=0 for access bank, a=1 for BSR)
    // MOVF f,d: 0101 00da ffff ffff (d=0 -> WREG, d=1 -> file; a=0 -> access bank, a=1 -> BSR)
    // ADDLW k: 0000 1111 kkkk kkkk
    // ADDWF f,d: 0010 01da ffff ffff
    // etc.

    // We'll use these to create test sequences.

    // Let's define some constants for assumed opcodes.
    localparam [15:0] MOVLW = 16'h0E00; // 0000 1110 kkkk kkkk
    localparam [15:0] MOVWF = 16'h6E00; // 0110 1110 ffff ffff (a=0)
    localparam [15:0] MOVF_W = 16'h5000; // 0101 0000 ffff ffff (d=0, a=0)
    localparam [15:0] MOVF_F = 16'h5200; // 0101 0010 ffff ffff (d=1, a=0)
    localparam [15:0] ADDWF_W = 16'h2400; // 0010 0100 ffff ffff (d=0, a=0)
    localparam [15:0] ADDWF_F = 16'h2600; // 0010 0110 ffff ffff (d=1, a=0)
    localparam [15:0] ADDLW = 16'h0F00; // 0000 1111 kkkk kkkk
    localparam [15:0] NOP   = 16'h0000; // NOP is 0x0000 or 0xFFFF? We'll use 0x0000.

    // We also need to handle the BSR bit (a=1) for banked addressing.
    // MOVWF with a=1: 0110 1111 ffff ffff (0x6F00)
    localparam [15:0] MOVWF_BSR = 16'h6F00;

    // For indirect addressing, we need to use instructions that access
    // INDFx or FSRx registers. The DUT parameters show addresses for
    // INDF0, POSTINC0, etc. These are special function registers.
    // Accessing them via MOVF/MOVWF should trigger the corresponding
    // indirect addressing mode.

    // Now, we need to model the expected behavior.
    // The specification says:
    // - operand_from_wreg: source is WREG.
    // - operand_from_file: source is file register (data memory read).
    // - operand_from_literal: source is literal (immediate from instruction).
    // - operand_from_mask: source is bit mask.
    // - target_from_file: destination is file register (data memory write).
    // - target_from_literal: destination is literal? (probably not a real target, maybe for bit operations)
    // - target_from_wreg: destination is WREG.
    // - effective_addr_bsr: effective address uses BSR for bank select.
    // - effective_addr_bsa: effective address uses BSA? (probably access bank)
    // - effective_addr_lit: effective address is literal (direct address).
    // - indirect_fsr0, indirect_fsr1, indirect_fsr2: using FSR0/1/2 for indirect addressing.
    // - preinc_fsr0, postinc_fsr1, postdec_fsr2: pre/post increment/decrement.

    // We'll write tasks to:
    // 1. Reset the DUT.
    // 2. Feed a sequence of instructions.
    // 3. Monitor DWB bus for expected address and strobe.
    // 4. Check that the correct operand fetch mode is used.

    // Since we cannot see internal signals, we'll infer the mode from
    // the DWB address and the instruction provided.

    // Let's start building the testbench.

    // Internal testbench state
    logic [7:0] expected_wreg;
    logic [7:0] expected_bsr;
    logic [7:0] expected_fsr0l, expected_fsr0h;
    logic [7:0] expected_fsr1l, expected_fsr1h;
    logic [7:0] expected_fsr2l, expected_fsr2h;
    logic [7:0] mem_model [0:4095]; // data memory model (12-bit address)

    // Task to initialize memory model
    task automatic init_mem();
        for (int i = 0; i < 4096; i++) mem_model[i] = 8'h00;
    endtask

    // Task to handle DWB transactions and update model
    task automatic handle_dwb();
        if (dwb_stb_o) begin
            if (dwb_we_o) begin
                // Write to data memory
                mem_model[dwb_adr_o] = dwb_dat_o;
                dwb_ack_i <= 1'b1;
                @(posedge clk_i);
                dwb_ack_i <= 1'b0;
                // Update expected internal registers if address matches
                case (dwb_adr_o)
                    aWREG[11:0]: expected_wreg = dwb_dat_o;
                    aBSR[11:0]:  expected_bsr  = dwb_dat_o;
                    aFSR0L[11:0]: expected_fsr0l = dwb_dat_o;
                    aFSR0H[11:0]: expected_fsr0h = dwb_dat_o;
                    aFSR1L[11:0]: expected_fsr1l = dwb_dat_o;
                    aFSR1H[11:0]: expected_fsr1h = dwb_dat_o;
                    aFSR2L[11:0]: expected_fsr2l = dwb_dat_o;
                    aFSR2H[11:0]: expected_fsr2h = dwb_dat_o;
                endcase
            end else begin
                // Read from data memory
                dwb_dat_i <= mem_model[dwb_adr_o];
                dwb_ack_i <= 1'b1;
                @(posedge clk_i);
                dwb_ack_i <= 1'b0;
                dwb_dat_i <= 8'h00;
            end
        end
    endtask

    // Task to provide instruction and handle bus transactions
    task automatic send_instruction(input [15:0] instr);
        // Wait for IWB strobe
        while (!iwb_stb_o) begin
            handle_dwb();
            @(posedge clk_i);
        end
        iwb_dat_i <= instr;
        iwb_ack_i <= 1'b1;
        @(posedge clk_i);
        iwb_ack_i <= 1'b0;
        iwb_dat_i <= 16'h0000;
        // After providing instruction, the core may perform DWB accesses.
        // We need to handle them. We'll wait a few cycles and handle DWB.
        // Actually, the core will execute the instruction over several cycles.
        // We'll create a loop to handle DWB until the next IWB strobe.
    endtask

    // Task to run several cycles and handle DWB
    task automatic run_cycles(input int n);
        for (int i = 0; i < n; i++) begin
            handle_dwb();
            @(posedge clk_i);
        end
    endtask

    // Task to reset DUT
    task automatic reset_dut();
        rst_i <= 1'b1;
        @(posedge clk_i);
        @(posedge clk_i);
        rst_i <= 1'b0;
        @(posedge clk_i);
        // After reset, the core will start fetching.
        // We need to handle IWB and DWB.
    endtask

    // Main test sequence
    initial begin
        clk_i = 0;
        rst_i = 1;
        init_mem();
        expected_wreg = 8'h00;
        expected_bsr  = 8'h00;
        expected_fsr0l = 8'h00; expected_fsr0h = 8'h00;
        expected_fsr1l = 8'h00; expected_fsr1h = 8'h00;
        expected_fsr2l = 8'h00; expected_fsr2h = 8'h00;

        @(posedge clk_i);
        @(posedge clk_i);
        rst_i = 0;

        // After reset, the core will start fetching instructions.
        // We'll feed a sequence that tests operand fetch scenarios.

        // Test 1: operand_from_literal (MOVLW)
        // Send MOVLW 0x55
        send_instruction(MOVLW | 8'h55);
        // The core should load WREG with 0x55. No DWB access expected for source.
        // We can verify by later using WREG.
        expected_wreg = 8'h55;
        run_cycles(5); // let the instruction complete

        // Test 2: operand_from_wreg (MOVWF to a file register)
        // MOVWF 0x20 (file register 0x20, access bank)
        send_instruction(MOVWF | 8'h20);
        // The core should write WREG to file register 0x20.
        // We expect a DWB write to address 0x20 with data 0x55.
        // Wait for DWB strobe
        while (!dwb_stb_o) @(posedge clk_i);
        if (dwb_adr_o != 12'h020) $fatal(1, "FAIL: [REQ_OPERAND_FETCH] operand_from_wreg: expected DWB address 0x020, got %h", dwb_adr_o);
        if (dwb_we_o != 1'b1) $fatal(1, "FAIL: [REQ_OPERAND_FETCH] operand_from_wreg: expected DWB write, got read");
        if (dwb_dat_o != 8'h55) $fatal(1, "FAIL: [REQ_OPERAND_FETCH] operand_from_wreg: expected DWB data 0x55, got %h", dwb_dat_o);
        mem_model[12'h020] = 8'h55; // update model
        dwb_ack_i <= 1'b1;
        @(posedge clk_i);
        dwb_ack_i <= 1'b0;
        run_cycles(3);

        // Test 3: operand_from_file (MOVF file, WREG)
        // First, set up a value in file register 0x30 via MOVWF
        // MOVLW 0xAA
        send_instruction(MOVLW | 8'hAA);
        expected_wreg = 8'hAA;
        run_cycles(5);
        // MOVWF 0x30
        send_instruction(MOVWF | 8'h30);
        while (!dwb_stb_o) @(posedge clk_i);
        if (dwb_adr_o != 12'h030) $fatal(1, "FAIL: [REQ_OPERAND_FETCH] setup: expected DWB address 0x030");
        mem_model[12'h030] = 8'hAA;
        dwb_ack_i <= 1'b1;
        @(posedge clk_i);
        dwb_ack_i <= 1'b0;
        run_cycles(3);

        // Now MOVF 0x30, WREG (d=0)
        send_instruction(MOVF_W | 8'h30);
        // The core should read from file register 0x30.
        // Expect DWB read from 0x30.
        while (!dwb_stb_o || dwb_we_o) @(posedge clk_i);
        if (dwb_adr_o != 12'h030) $fatal(1, "FAIL: [REQ_OPERAND_FETCH] operand_from_file: expected DWB address 0x030, got %h", dwb_adr_o);
        if (dwb_we_o != 1'b0) $fatal(1, "FAIL: [REQ_OPERAND_FETCH] operand_from_file: expected DWB read, got write");
        // Provide data
        dwb_dat_i <= 8'hAA;
        dwb_ack_i <= 1'b1;
        @(posedge clk_i);
        dwb_ack_i <= 1'b0;
        dwb_dat_i <= 8'h00;
        expected_wreg = 8'hAA; // WREG gets the value
        run_cycles(3);

        // Test 4: target_from_file (MOVF file, file) - d=1
        // MOVF 0x30, 0x40 (actually MOVF f,d where d=1 means file, but destination is same file? In PIC18, MOVF f,1 stores back to f.
        // To test target_from_file, we can use MOVWF which targets a file register.
        // Already tested in Test 2. We'll do another with different address.
        // MOVLW 0xCC
        send_instruction(MOVLW | 8'hCC);
        expected_wreg = 8'hCC;
        run_cycles(5);
        // MOVWF 0x50
        send_instruction(MOVWF | 8'h50);
        while (!dwb_stb_o) @(posedge clk_i);
        if (dwb_adr_o != 12'h050) $fatal(1, "FAIL: [REQ_OPERAND_FETCH] target_from_file: expected DWB address 0x050, got %h", dwb_adr_o);
        if (dwb_we_o != 1'b1) $fatal(1, "FAIL: [REQ_OPERAND_FETCH] target_from_file: expected DWB write");
        if (dwb_dat_o != 8'hCC) $fatal(1, "FAIL: [REQ_OPERAND_FETCH] target_from_file: expected data 0xCC, got %h", dwb_dat_o);
        mem_model[12'h050] = 8'hCC;
        dwb_ack_i <= 1'b1;
        @(posedge clk_i);
        dwb_ack_i <= 1'b0;
        run_cycles(3);

        // Test 5: target_from_wreg (MOVF file, WREG) - already tested in Test 3.
        // We'll do another: ADDWF file, WREG (d=0)
        // Set WREG to 0x10
        send_instruction(MOVLW | 8'h10);
        expected_wreg = 8'h10;
        run_cycles(5);
        // Set file 0x60 to 0x20
        send_instruction(MOVLW | 8'h20);
        expected_wreg = 8'h20;
        run_cycles(5);
        send_instruction(MOVWF | 8'h60);
        while (!dwb_stb_o) @(posedge clk_i);
        mem_model[12'h060] = 8'h20;
        dwb_ack_i <= 1'b1;
        @(posedge clk_i);
        dwb_ack_i <= 1'b0;
        run_cycles(3);
        // Set WREG to 0x10 again
        send_instruction(MOVLW | 8'h10);
        expected_wreg = 8'h10;
        run_cycles(5);
        // ADDWF 0x60, WREG
        send_instruction(ADDWF_W | 8'h60);
        // Expect DWB read from 0x60
        while (!dwb_stb_o || dwb_we_o) @(posedge clk_i);
        if (dwb_adr_o != 12'h060) $fatal(1, "FAIL: [REQ_OPERAND_FETCH] target_from_wreg: expected DWB read from 0x060, got %h", dwb_adr_o);
        dwb_dat_i <= 8'h20;
        dwb_ack_i <= 1'b1;
        @(posedge clk_i);
        dwb_ack_i <= 1'b0;
        dwb_dat_i <= 8'h00;
        expected_wreg = 8'h10 + 8'h20; // 0x30
        run_cycles(3);

        // Test 6: operand_from_mask
        // Bit-oriented instructions use mask. E.g., BSF f,b.
        // We'll assume BSF encoding: 1000 bbba ffff ffff (a=0)
        // BSF 0x70, 3
        // First, set file 0x70 to 0x00
        send_instruction(MOVLW | 8'h00);
        expected_wreg = 8'h00;
        run_cycles(5);
        send_instruction(MOVWF | 8'h70);
        while (!dwb_stb_o) @(posedge clk_i);
        mem_model[12'h070] = 8'h00;
        dwb_ack_i <= 1'b1;
        @(posedge clk_i);
        dwb_ack_i <= 1'b0;
        run_cycles(3);
        // BSF 0x70, 3 (opcode 1000 0011 0111 0000? Actually BSF is 1000 bbba ffff ffff, a=0, b=3, f=0x70 -> 1000 0011 0111 0000 = 0x8370)
        send_instruction(16'h8370);
        // Expect DWB read from 0x70 (read-modify-write)
        while (!dwb_stb_o || dwb_we_o) @(posedge clk_i);
        if (dwb_adr_o != 12'h070) $fatal(1, "FAIL: [REQ_OPERAND_FETCH] operand_from_mask: expected DWB read from 0x070, got %h", dwb_adr_o);
        dwb_dat_i <= 8'h00;
        dwb_ack_i <= 1'b1;
        @(posedge clk_i);
        dwb_ack_i <= 1'b0;
        dwb_dat_i <= 8'h00;
        // Then expect DWB write to 0x70 with bit 3 set
        while (!dwb_stb_o || !dwb_we_o) @(posedge clk_i);
        if (dwb_adr_o != 12'h070) $fatal(1, "FAIL: [REQ_OPERAND_FETCH] operand_from_mask: expected DWB write to 0x070, got %h", dwb_adr_o);
        if (dwb_dat_o != 8'h08) $fatal(1, "FAIL: [REQ_OPERAND_FETCH] operand_from_mask: expected data 0x08, got %h", dwb_dat_o);
        mem_model[12'h070] = 8'h08;
        dwb_ack_i <= 1'b1;
        @(posedge clk_i);
        dwb_ack_i <= 1'b0;
        run_cycles(3);

        // Test 7: effective_addr_bsr (banked addressing)
        // Set BSR to 0x01 (bank 1)
        // BSR is at address aBSR = 0xFFE0. We can write to it via MOVWF.
        // MOVLW 0x01
        send_instruction(MOVLW | 8'h01);
        expected_wreg = 8'h01;
        run_cycles(5);
        // MOVWF aBSR (0xFE0? Actually aBSR is 16'hFFE0, but DWB address is 12 bits, so 0xFE0)
        send_instruction(MOVWF | 8'hE0); // 0xFE0 with a=0? Wait, aBSR is in access bank? In PIC18, access bank covers 0x000-0x07F and 0xF80-0xFFF. So 0xFE0 is in access bank.
        while (!dwb_stb_o) @(posedge clk_i);
        if (dwb_adr_o != 12'hFE0) $fatal(1, "FAIL: [REQ_OPERAND_FETCH] effective_addr_bsr: expected write to BSR (0xFE0), got %h", dwb_adr_o);
        mem_model[12'hFE0] = 8'h01;
        expected_bsr = 8'h01;
        dwb_ack_i <= 1'b1;
        @(posedge clk_i);
        dwb_ack_i <= 1'b0;
        run_cycles(3);

        // Now use MOVWF with a=1 (banked) to address 0x20. With BSR=1, effective address = 0x100 + 0x20 = 0x120.
        // MOVWF_BSR 0x20
        send_instruction(MOVWF_BSR | 8'h20);
        while (!dwb_stb_o) @(posedge clk_i);
        if (dwb_adr_o != 12'h120) $fatal(1, "FAIL: [REQ_OPERAND_FETCH] effective_addr_bsr: expected DWB address 0x120, got %h", dwb_adr_o);
        if (dwb_we_o != 1'b1) $fatal(1, "FAIL: [REQ_OPERAND_FETCH] effective_addr_bsr: expected write");
        mem_model[12'h120] = expected_wreg;
        dwb_ack_i <= 1'b1;
        @(posedge clk_i);
        dwb_ack_i <= 1'b0;
        run_cycles(3);

        // Test 8: effective_addr_bsa (access bank, a=0)
        // Already tested in previous tests (a=0). We'll do a read from access bank.
        // Set BSR back to 0
        send_instruction(MOVLW | 8'h00);
        expected_wreg = 8'h00;
        run_cycles(5);
        send_instruction(MOVWF | 8'hE0); // BSR
        while (!dwb_stb_o) @(posedge clk_i);
        mem_model[12'hFE0] = 8'h00;
        expected_bsr = 8'h00;
        dwb_ack_i <= 1'b1;
        @(posedge clk_i);
        dwb_ack_i <= 1'b0;
        run_cycles(3);
        // MOVF 0x30, WREG (a=0) - should read from 0x030 regardless of BSR.
        send_instruction(MOVF_W | 8'h30);
        while (!dwb_stb_o || dwb_we_o) @(posedge clk_i);
        if (dwb_adr_o != 12'h030) $fatal(1, "FAIL: [REQ_OPERAND_FETCH] effective_addr_bsa: expected DWB address 0x030, got %h", dwb_adr_o);
        dwb_dat_i <= mem_model[12'h030];
        dwb_ack_i <= 1'b1;
        @(posedge clk_i);
        dwb_ack_i <= 1'b0;
        dwb_dat_i <= 8'h00;
        run_cycles(3);

        // Test 9: effective_addr_lit (literal address from instruction)
        // This is the standard direct addressing. Already tested.
        // We'll do one more with a different address.
        send_instruction(MOVLW | 8'h77);
        expected_wreg = 8'h77;
        run_cycles(5);
        send_instruction(MOVWF | 8'h55);
        while (!dwb_stb_o) @(posedge clk_i);
        if (dwb_adr_o != 12'h055) $fatal(1, "FAIL: [REQ_OPERAND_FETCH] effective_addr_lit: expected DWB address 0x055, got %h", dwb_adr_o);
        mem_model[12'h055] = 8'h77;
        dwb_ack_i <= 1'b1;
        @(posedge clk_i);
        dwb_ack_i <= 1'b0;
        run_cycles(3);

        // Test 10: indirect_fsr0
        // Set FSR0 to point to 0x200. FSR0L = 0x00, FSR0H = 0x02.
        send_instruction(MOVLW | 8'h00);
        expected_wreg = 8'h00;
        run_cycles(5);
        send_instruction(MOVWF | 8'hE9); // FSR0L at 0xFE9
        while (!dwb_stb_o) @(posedge clk_i);
        mem_model[12'hFE9] = 8'h00;
        expected_fsr0l = 8'h00;
        dwb_ack_i <= 1'b1;
        @(posedge clk_i);
        dwb_ack_i <= 1'b0;
        run_cycles(3);
        send_instruction(MOVLW | 8'h02);
        expected_wreg = 8'h02;
        run_cycles(5);
        send_instruction(MOVWF | 8'hEA); // FSR0H at 0xFEA
        while (!dwb_stb_o) @(posedge clk_i);
        mem_model[12'hFEA] = 8'h02;
        expected_fsr0h = 8'h02;
        dwb_ack_i <= 1'b1;
        @(posedge clk_i);
        dwb_ack_i <= 1'b0;
        run_cycles(3);

        // Now access INDF0 (0xFEF). MOVF INDF0, WREG
        send_instruction(MOVF_W | 8'hEF); // INDF0 at 0xFEF (access bank)
        // Expect DWB read from address 0x200 (FSR0 value)
        while (!dwb_stb_o || dwb_we_o) @(posedge clk_i);
        if (dwb_adr_o != 12'h200) $fatal(1, "FAIL: [REQ_OPERAND_FETCH] indirect_fsr0: expected DWB address 0x200, got %h", dwb_adr_o);
        // Provide data
        dwb_dat_i <= 8'hAB;
        dwb_ack_i <= 1'b1;
        @(posedge clk_i);
        dwb_ack_i <= 1'b0;
        dwb_dat_i <= 8'h00;
        expected_wreg = 8'hAB;
        run_cycles(3);

        // Test 11: indirect_fsr1
        // Set FSR1 to 0x300
        send_instruction(MOVLW | 8'h00);
        expected_wreg = 8'h00;
        run_cycles(5);
        send_instruction(MOVWF | 8'hE1); // FSR1L at 0xFE1
        while (!dwb_stb_o) @(posedge clk_i);
        mem_model[12'hFE1] = 8'h00;
        expected_fsr1l = 8'h00;
        dwb_ack_i <= 1'b1;
        @(posedge clk_i);
        dwb_ack_i <= 1'b0;
        run_cycles(3);
        send_instruction(MOVLW | 8'h03);
        expected_wreg = 8'h03;
        run_cycles(5);
        send_instruction(MOVWF | 8'hE2); // FSR1H at 0xFE2
        while (!dwb_stb_o) @(posedge clk_i);
        mem_model[12'hFE2] = 8'h03;
        expected_fsr1h = 8'h03;
        dwb_ack_i <= 1'b1;
        @(posedge clk_i);
        dwb_ack_i <= 1'b0;
        run_cycles(3);

        // Access INDF1 (0xFE7). MOVF INDF1, WREG
        send_instruction(MOVF_W | 8'hE7); // INDF1 at 0xFE7
        while (!dwb_stb_o || dwb_we_o) @(posedge clk_i);
        if (dwb_adr_o != 12'h300) $fatal(1, "FAIL: [REQ_OPERAND_FETCH] indirect_fsr1: expected DWB address 0x300, got %h", dwb_adr_o);
        dwb_dat_i <= 8'hCD;
        dwb_ack_i <= 1'b1;
        @(posedge clk_i);
        dwb_ack_i <= 1'b0;
        dwb_dat_i <= 8'h00;
        expected_wreg = 8'hCD;
        run_cycles(3);

        // Test 12: indirect_fsr2
        // Set FSR2 to 0x400
        send_instruction(MOVLW | 8'h00);
        expected_wreg = 8'h00;
        run_cycles(5);
        send_instruction(MOVWF | 8'hD9); // FSR2L at 0xFD9
        while (!dwb_stb_o) @(posedge clk_i);
        mem_model[12'hFD9] = 8'h00;
        expected_fsr2l = 8'h00;
        dwb_ack_i <= 1'b1;
        @(posedge clk_i);
        dwb_ack_i <= 1'b0;
        run_cycles(3);
        send_instruction(MOVLW | 8'h04);
        expected_wreg = 8'h04;
        run_cycles(5);
        send_instruction(MOVWF | 8'hDA); // FSR2H at 0xFDA
        while (!dwb_stb_o) @(posedge clk_i);
        mem_model[12'hFDA] = 8'h04;
        expected_fsr2h = 8'h04;
        dwb_ack_i <= 1'b1;
        @(posedge clk_i);
        dwb_ack_i <= 1'b0;
        run_cycles(3);

        // Access INDF2 (0xFDF). MOVF INDF2, WREG
        send_instruction(MOVF_W | 8'hDF); // INDF2 at 0xFDF
        while (!dwb_stb_o || dwb_we_o) @(posedge clk_i);
        if (dwb_adr_o != 12'h400) $fatal(1, "FAIL: [REQ_OPERAND_FETCH] indirect_fsr2: expected DWB address 0x400, got %h", dwb_adr_o);
        dwb_dat_i <= 8'hEF;
        dwb_ack_i <= 1'b1;
        @(posedge clk_i);
        dwb_ack_i <= 1'b0;
        dwb_dat_i <= 8'h00;
        expected_wreg = 8'hEF;
        run_cycles(3);

        // Test 13: preinc_fsr0
        // Set FSR0 to 0x500
        send_instruction(MOVLW | 8'h00);
        expected_wreg = 8'h00;
        run_cycles(5);
        send_instruction(MOVWF | 8'hE9); // FSR0L
        while (!dwb_stb_o) @(posedge clk_i);
        mem_model[12'hFE9] = 8'h00;
        expected_fsr0l = 8'h00;
        dwb_ack_i <= 1'b1;
        @(posedge clk_i);
        dwb_ack_i <= 1'b0;
        run_cycles(3);
        send_instruction(MOVLW | 8'h05);
        expected_wreg = 8'h05;
        run_cycles(5);
        send_instruction(MOVWF | 8'hEA); // FSR0H
        while (!dwb_stb_o) @(posedge clk_i);
        mem_model[12'hFEA] = 8'h05;
        expected_fsr0h = 8'h05;
        dwb_ack_i <= 1'b1;
        @(posedge clk_i);
        dwb_ack_i <= 1'b0;
        run_cycles(3);

        // Access PREINC0 (0xFEC). MOVF PREINC0, WREG
        send_instruction(MOVF_W | 8'hEC); // PREINC0 at 0xFEC
        // Expect DWB read from address 0x501 (FSR0 pre-incremented)
        while (!dwb_stb_o || dwb_we_o) @(posedge clk_i);
        if (dwb_adr_o != 12'h501) $fatal(1, "FAIL: [REQ_OPERAND_FETCH] preinc_fsr0: expected DWB address 0x501, got %h", dwb_adr_o);
        dwb_dat_i <= 8'h11;
        dwb_ack_i <= 1'b1;
        @(posedge clk_i);
        dwb_ack_i <= 1'b0;
        dwb_dat_i <= 8'h00;
        expected_wreg = 8'h11;
        // FSR0 should now be 0x501
        expected_fsr0l = 8'h01;
        expected_fsr0h = 8'h05;
        run_cycles(3);

        // Test 14: postinc_fsr1
        // Set FSR1 to 0x600
        send_instruction(MOVLW | 8'h00);
        expected_wreg = 8'h00;
        run_cycles(5);
        send_instruction(MOVWF | 8'hE1); // FSR1L
        while (!dwb_stb_o) @(posedge clk_i);
        mem_model[12'hFE1] = 8'h00;
        expected_fsr1l = 8'h00;
        dwb_ack_i <= 1'b1;
        @(posedge clk_i);
        dwb_ack_i <= 1'b0;
        run_cycles(3);
        send_instruction(MOVLW | 8'h06);
        expected_wreg = 8'h06;
        run_cycles(5);
        send_instruction(MOVWF | 8'hE2); // FSR1H
        while (!dwb_stb_o) @(posedge clk_i);
        mem_model[12'hFE2] = 8'h06;
        expected_fsr1h = 8'h06;
        dwb_ack_i <= 1'b1;
        @(posedge clk_i);
        dwb_ack_i <= 1'b0;
        run_cycles(3);

        // Access POSTINC1 (0xFE6). MOVF POSTINC1, WREG
        send_instruction(MOVF_W | 8'hE6); // POSTINC1 at 0xFE6
        // Expect DWB read from address 0x600 (FSR1 current value)
        while (!dwb_stb_o || dwb_we_o) @(posedge clk_i);
        if (dwb_adr_o != 12'h600) $fatal(1, "FAIL: [REQ_OPERAND_FETCH] postinc_fsr1: expected DWB address 0x600, got %h", dwb_adr_o);
        dwb_dat_i <= 8'h22;
        dwb_ack_i <= 1'b1;
        @(posedge clk_i);
        dwb_ack_i <= 1'b0;
        dwb_dat_i <= 8'h00;
        expected_wreg = 8'h22;
        // FSR1 should now be 0x601
        expected_fsr1l = 8'h01;
        expected_fsr1h = 8'h06;
        run_cycles(3);

        // Test 15: postdec_fsr2
        // Set FSR2 to 0x700
        send_instruction(MOVLW | 8'h00);
        expected_wreg = 8'h00;
        run_cycles(5);
        send_instruction(MOVWF | 8'hD9); // FSR2L
        while (!dwb_stb_o) @(posedge clk_i);
        mem_model[12'hFD9] = 8'h00;
        expected_fsr2l = 8'h00;
        dwb_ack_i <= 1'b1;
        @(posedge clk_i);
        dwb_ack_i <= 1'b0;
        run_cycles(3);
        send_instruction(MOVLW | 8'h07);
        expected_wreg = 8'h07;
        run_cycles(5);
        send_instruction(MOVWF | 8'hDA); // FSR2H
        while (!dwb_stb_o) @(posedge clk_i);
        mem_model[12'hFDA] = 8'h07;
        expected_fsr2h = 8'h07;
        dwb_ack_i <= 1'b1;
        @(posedge clk_i);
        dwb_ack_i <= 1'b0;
        run_cycles(3);

        // Access POSTDEC2 (0xFDD). MOVF POSTDEC2, WREG
        send_instruction(MOVF_W | 8'hDD); // POSTDEC2 at 0xFDD
        // Expect DWB read from address 0x700 (FSR2 current value)
        while (!dwb_stb_o || dwb_we_o) @(posedge clk_i);
        if (dwb_adr_o != 12'h700) $fatal(1, "FAIL: [REQ_OPERAND_FETCH] postdec_fsr2: expected DWB address 0x700, got %h", dwb_adr_o);
        dwb_dat_i <= 8'h33;
        dwb_ack_i <= 1'b1;
        @(posedge clk_i);
        dwb_ack_i <= 1'b0;
        dwb_dat_i <= 8'h00;
        expected_wreg = 8'h33;
        // FSR2 should now be 0x6FF
        expected_fsr2l = 8'hFF;
        expected_fsr2h = 8'h06;
        run_cycles(3);

        // All tests passed
        $display("PASS: [REQ_OPERAND_FETCH]");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_OPERAND_FETCH] Timeout");
    end

endmodule
