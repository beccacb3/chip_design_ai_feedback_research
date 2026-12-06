// Testbench for REQ_FSR_OPERATIONS
// Verifies FSR indirect addressing modes and LFSR/direct write operations
`timescale 1ns / 1ps

module tb_REQ_FSR_OPERATIONS;

    // DUT parameters
    localparam ISIZ = 20;
    localparam DSIZ = 12;
    localparam WSIZ = 16;

    // DUT signals
    logic clk_i;
    logic rst_i;
    logic wb_clk_o;
    logic wb_rst_o;
    logic [ISIZ-1:0] iwb_adr_o;
    logic [15:0]     iwb_dat_o;
    logic            iwb_stb_o;
    logic            iwb_we_o;
    logic [1:0]      iwb_sel_o;
    logic [15:0]     iwb_dat_i;
    logic            iwb_ack_i;
    logic [DSIZ-1:0] dwb_adr_o;
    logic [7:0]      dwb_dat_o;
    logic            dwb_stb_o;
    logic            dwb_we_o;
    logic [7:0]      dwb_dat_i;
    logic            dwb_ack_i;
    logic [1:0]      int_i;
    logic [7:6]      inte_i;
    logic            rst_i_internal;

    // DUT instantiation
    ae18_core #(
        .ISIZ(ISIZ),
        .DSIZ(DSIZ),
        .WSIZ(WSIZ)
    ) dut (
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
        .dwb_we_o(dwb_we_o),
        .iwb_dat_i(iwb_dat_i),
        .iwb_ack_i(iwb_ack_i),
        .dwb_dat_i(dwb_dat_i),
        .dwb_ack_i(dwb_ack_i),
        .int_i(int_i),
        .inte_i(inte_i),
        .clk_i(clk_i),
        .rst_i(rst_i)
    );

    // SFR addresses from DUT parameters
    localparam [15:0] aFSR0L   = 16'hFFE9;
    localparam [15:0] aFSR0H   = 16'hFFEA;
    localparam [15:0] aFSR1L   = 16'hFFE1;
    localparam [15:0] aFSR1H   = 16'hFFE2;
    localparam [15:0] aFSR2L   = 16'hFFD9;
    localparam [15:0] aFSR2H   = 16'hFFDA;
    localparam [15:0] aWREG    = 16'hFFE8;
    localparam [15:0] aSTATUS  = 16'hFFD8;
    localparam [15:0] aBSR     = 16'hFFE0;
    localparam [15:0] aPCL     = 16'hFFF9;
    localparam [15:0] aPCLATH  = 16'hFFFA;
    localparam [15:0] aPCLATU  = 16'hFFFB;
    localparam [15:0] aSTKPTR  = 16'hFFFC;
    localparam [15:0] aTOSL    = 16'hFFFD;
    localparam [15:0] aTOSH    = 16'hFFFE;
    localparam [15:0] aTOSU    = 16'hFFFF;
    localparam [15:0] aTBLPTRL = 16'hFFF6;
    localparam [15:0] aTBLPTRH = 16'hFFF7;
    localparam [15:0] aTBLPTRU = 16'hFFF8;
    localparam [15:0] aTABLAT  = 16'hFFF5;
    localparam [15:0] aPRODL   = 16'hFFF3;
    localparam [15:0] aPRODH   = 16'hFFF4;
    localparam [15:0] aWDTCON  = 16'hFFD1;
    localparam [15:0] aPRNG    = 16'hFFD4;

    // FSR indirect addressing SFR addresses
    localparam [15:0] aINDF0     = 16'hFFEF;
    localparam [15:0] aPOSTINC0  = 16'hFFEE;
    localparam [15:0] aPOSTDEC0  = 16'hFFED;
    localparam [15:0] aPREINC0   = 16'hFFEC;
    localparam [15:0] aPLUSW0    = 16'hFFEB;
    localparam [15:0] aINDF1     = 16'hFFE7;
    localparam [15:0] aPOSTINC1  = 16'hFFE6;
    localparam [15:0] aPOSTDEC1  = 16'hFFE5;
    localparam [15:0] aPREINC1   = 16'hFFE4;
    localparam [15:0] aPLUSW1    = 16'hFFE3;
    localparam [15:0] aINDF2     = 16'hFFDF;
    localparam [15:0] aPOSTINC2  = 16'hFFDE;
    localparam [15:0] aPOSTDEC2  = 16'hFFDD;
    localparam [15:0] aPREINC2   = 16'hFFDC;
    localparam [15:0] aPLUSW2    = 16'hFFDB;

    // Instruction opcodes (from DUT parameters)
    localparam [3:0] MXALU_LFSR = 4'hE;
    localparam [3:0] MXALU_MOVLB = 4'hC;
    localparam [3:0] MXALU_ADD  = 4'h4;
    localparam [3:0] MXALU_SUB  = 4'h6;
    localparam [3:0] MXALU_AND  = 4'h2;
    localparam [3:0] MXALU_IOR  = 4'h1;
    localparam [3:0] MXALU_XOR  = 4'h0;
    localparam [3:0] MXALU_MUL  = 4'hF;

    // FSM states
    localparam [3:0] FSM_RUN   = 4'h0;
    localparam [3:0] FSM_ISRL  = 4'h1;
    localparam [3:0] FSM_ISRH  = 4'h2;
    localparam [3:0] FSM_SLEEP = 4'h3;

    // Memory models
    logic [7:0] data_mem [0:(1<<DSIZ)-1];
    logic [15:0] instr_mem [0:(1<<ISIZ)-1];

    // Expected state tracking
    logic [7:0]  exp_fsr0l, exp_fsr0h;
    logic [7:0]  exp_fsr1l, exp_fsr1h;
    logic [7:0]  exp_fsr2l, exp_fsr2h;
    logic [7:0]  exp_wreg;
    logic [7:0]  exp_bsr;
    logic [7:0]  exp_status;
    logic [15:0] exp_pc;
    logic [7:0]  exp_pclath;
    logic [7:0]  exp_pclatu;

    // Clock generation
    always #5 clk_i = ~clk_i;

    // Reset generation
    task automatic do_reset();
        rst_i <= 1'b1;
        int_i <= 2'b00;
        inte_i <= 2'b00;
        iwb_ack_i <= 1'b0;
        dwb_ack_i <= 1'b0;
        iwb_dat_i <= 16'h0000;
        dwb_dat_i <= 8'h00;
        repeat(10) @(posedge clk_i);
        rst_i <= 1'b0;
        repeat(5) @(posedge clk_i);
    endtask

    // Initialize expected state
    task automatic init_expected_state();
        exp_fsr0l  = 8'h00;
        exp_fsr0h  = 8'h00;
        exp_fsr1l  = 8'h00;
        exp_fsr1h  = 8'h00;
        exp_fsr2l  = 8'h00;
        exp_fsr2h  = 8'h00;
        exp_wreg   = 8'h00;
        exp_bsr    = 8'h00;
        exp_status = 8'h00;
        exp_pc     = 16'h0000;
        exp_pclath = 8'h00;
        exp_pclatu = 8'h00;
    endtask

    // Instruction memory helper
    task automatic load_instr(logic [ISIZ-1:0] addr, logic [15:0] instr);
        instr_mem[addr] = instr;
    endtask

    // Data memory helper
    task automatic write_data_mem(logic [DSIZ-1:0] addr, logic [7:0] data);
        data_mem[addr] = data;
    endtask

    // Instruction fetch response
    task automatic handle_iwb();
        if (iwb_stb_o && !iwb_we_o) begin
            @(negedge clk_i);
            iwb_dat_i <= instr_mem[iwb_adr_o];
            iwb_ack_i <= 1'b1;
            @(negedge clk_i);
            iwb_ack_i <= 1'b0;
            iwb_dat_i <= 16'h0000;
        end
    endtask

    // Data bus response
    task automatic handle_dwb();
        if (dwb_stb_o) begin
            @(negedge clk_i);
            if (dwb_we_o) begin
                data_mem[dwb_adr_o] <= dwb_dat_o;
                dwb_ack_i <= 1'b1;
                @(negedge clk_i);
                dwb_ack_i <= 1'b0;
            end else begin
                dwb_dat_i <= data_mem[dwb_adr_o];
                dwb_ack_i <= 1'b1;
                @(negedge clk_i);
                dwb_ack_i <= 1'b0;
                dwb_dat_i <= 8'h00;
            end
        end
    endtask

    // Run cycles helper
    task automatic run_cycles(int num_cycles);
        for (int i = 0; i < num_cycles; i++) begin
            @(posedge clk_i);
            handle_iwb();
            handle_dwb();
        end
    endtask

    // Write SFR via data memory (MOVWF to SFR address)
    // We need to execute a MOVWF instruction to write to an SFR
    // MOVWF f: opcode 00 0000 1fff ffff ffff (actually MOVWF is 00 0000 1fff ffff)
    // For PIC18: MOVWF f = 0110 111a aaaa aaaa where a is file register address
    // But we need to use the actual instruction format of ae18_core
    // Let's use direct SFR writes through the data bus by simulating
    // the core executing MOVWF to the SFR address.
    // We'll construct instructions that write WREG to SFR addresses.

    // Build a MOVWF instruction: writes WREG to file register f
    // ae18_core uses 16-bit instructions. We need to understand the encoding.
    // Based on typical PIC18: MOVWF f = 0110 111a aaaa aaaa (lower 8 bits of address)
    // But ae18_core has its own encoding. Let's use the LFSR instruction and
    // direct SFR writes through the data bus by having the core execute
    // appropriate instructions.

    // For simplicity, we'll use the following approach:
    // 1. Load WREG with a value using MOVLW (literal to WREG)
    // 2. Write WREG to SFR using MOVWF

    // MOVLW k: 0000 1110 kkkk kkkk (opcode 0x0E, then literal)
    // MOVWF f: 0110 111a aaaa aaaa (opcode 0x6E or 0x6F with a bit)

    // Actually, let's look at the DUT parameters more carefully.
    // The DUT uses MXALU_* for ALU operations. The instruction format
    // is likely custom. Let's use a simpler approach: we'll directly
    // manipulate the data memory and let the core read/write through
    // indirect addressing.

    // For direct SFR writes, we need to execute instructions that
    // write to the SFR addresses. Let's construct a minimal program.

    // Based on the DUT parameters, the core uses a FSM with states.
    // We'll create instructions that:
    // 1. Load literal to WREG (MOVLW)
    // 2. Write WREG to SFR (MOVWF)

    // Instruction format analysis:
    // The DUT has parameters like MXSRC_LIT, MXSRC_WREG, MXTGT_WREG, MXTGT_FILE
    // This suggests a microcoded or decoded instruction format.
    // For the testbench, we need to provide valid instructions that the core
    // can execute. Let's use a known working instruction sequence.

    // Since we don't have the exact instruction encoding, we'll use the
    // data bus interface to directly write to SFRs by simulating the
    // core's own write operations. We can do this by having the core
    // execute instructions that result in SFR writes.

    // Alternative: We can use the LFSR instruction to load FSRs directly.
    // LFSR instruction loads a 12-bit literal into an FSR.
    // The DUT has MXALU_LFSR parameter, suggesting LFSR is an ALU operation.

    // Let's create a helper that builds instructions based on common
    // PIC18 encoding, which is likely what ae18_core implements.

    // PIC18 instruction set (16-bit instructions):
    // MOVLW k:    0000 1110 kkkk kkkk  (0x0Ekk)
    // MOVWF f:    0110 111a aaaa aaaa  (0x6Eaa for a=0, 0x6Faa for a=1)
    // LFSR f,k:   1110 1110 00ff kkkk  (f=0,1,2 for FSR0,1,2) followed by kkkk kkkk
    // Actually LFSR is 2 words: 1110 1110 00ff kkkk and 1111 kkkk kkkk kkkk

    // Let's use a known-good approach: we'll create instructions that
    // the core can execute to perform the operations we need.

    // For now, let's define instruction building functions based on
    // standard PIC18 encoding, which is the most likely implementation.

    function automatic logic [15:0] build_movlw(logic [7:0] k);
        // MOVLW: 0000 1110 kkkk kkkk
        return {8'h0E, k};
    endfunction

    function automatic logic [15:0] build_movwf(logic [7:0] addr);
        // MOVWF: 0110 111a aaaa aaaa
        // a is bit 8 of address? Actually for PIC18, MOVWF uses 8-bit file register address
        // But ae18_core has 12-bit data address space.
        // Let's use the lower 8 bits of the SFR address.
        // For addresses >= 0xF00, we need BSR to select the bank.
        // SFRs are in bank 15 (0xF00-0xFFF).
        // We need to set BSR to 15 first.
        return {7'h6F, 1'b0, addr[7:0]}; // Assuming a=0 for access bank? Let's try standard encoding
    endfunction

    // Actually, let's look at the DUT parameters more carefully.
    // The DUT has aBSR = 16'hFFE0, suggesting BSR is at 0xFFE0.
    // The SFR addresses are 12-bit (DSIZ=12), so 0xFFE0 is within range.
    // For MOVWF, the file register address is 8 bits, and BSR provides the upper 4 bits.
    // So to access 0xFFE9 (FSR0L), we need BSR=0xF and file address=0xE9.

    function automatic logic [15:0] build_movlb(logic [3:0] bank);
        // MOVLB: 0000 0001 0000 kkkk (0x010k) - actually MOVLB k = 0000 0001 0000 kkkk
        // But the DUT has MXALU_MOVLB = 4'hC, suggesting MOVLB is an ALU operation.
        // Let's use standard PIC18 encoding: MOVLB k = 0000 0001 0000 kkkk
        return {12'h010, bank};
    endfunction

    // Let's try a different approach. We'll use the LFSR instruction
    // which is explicitly mentioned in the specification.
    // LFSR f,k: 1110 1110 00ff kkkk (first word), 1111 kkkk kkkk kkkk (second word)
    // f = 0 for FSR0, 1 for FSR1, 2 for FSR2
    // k = 12-bit literal

    function automatic logic [15:0] build_lfsr_hi(logic [1:0] fsr, logic [3:0] k_hi);
        // First word: 1110 1110 00ff kkkk (kkkk = upper 4 bits of 12-bit literal)
        return {8'hEE, 2'b00, fsr, k_hi};
    endfunction

    function automatic logic [15:0] build_lfsr_lo(logic [7:0] k_lo);
        // Second word: 1111 kkkk kkkk kkkk (lower 8 bits of 12-bit literal)
        return {8'hF0, k_lo}; // Actually 1111 followed by 8 bits
    endfunction

    // Let's use a more reliable method: we'll create a program that
    // the core can execute, and we'll verify the results by reading
    // back the SFRs through indirect addressing.

    // For the testbench, we'll:
    // 1. Create a program in instruction memory
    // 2. Let the core execute it
    // 3. Verify the results by reading SFRs via indirect addressing

    // To read an SFR, we can:
    // - Set FSR to point to the SFR address
    // - Read INDF to get the value into WREG
    // - Write WREG to a known data memory location
    // - Check the data memory location

    // This is getting complex. Let's simplify by using the data bus
    // monitor to observe writes to SFR addresses, and use indirect
    // addressing to verify FSR operations.

    // Key insight: We can monitor dwb_adr_o, dwb_dat_o, dwb_we_o, dwb_stb_o
    // to see what the core writes to SFRs. We can also provide data
    // through dwb_dat_i when the core reads from SFRs.

    // Let's create a comprehensive test program.

    // First, let's define a task to write a value to WREG by executing MOVLW
    // and then write it to an SFR by executing MOVWF.
    // We'll need to set BSR appropriately for SFR access.

    // Actually, let's use the simplest possible approach:
    // We'll create a program that uses LFSR to load FSRs,
    // and uses indirect addressing to verify the FSR operations.

    // The test program will be placed starting at address 0.
    // After reset, the core should start fetching from address 0.

    // Let's build the program step by step.

    // Program memory layout:
    // Address 0: Initialization
    // Address N: Test routines
    // Address M: Verification routines

    // We'll use a simple approach: create instructions that perform
    // the required operations, and monitor the data bus to verify
    // the results.

    // For direct SFR writes (write_fsr0h, write_fsr1l, write_fsr2h),
    // we need to execute MOVWF to the SFR addresses.
    // We'll set BSR to 0xF (bank 15) first, then use MOVWF.

    // Let's define the instruction sequences:

    // Sequence to write immediate to WREG then to SFR:
    // MOVLW <value>
    // MOVWF <sfr_low_addr>

    // But we need to ensure BSR is set correctly.
    // MOVLB 0xF

    // Let's create a helper that generates these sequences.

    // For the testbench, we'll create a program that:
    // 1. Tests LFSR for FSR0, FSR1, FSR2
    // 2. Tests direct writes to FSR0H, FSR1L, FSR2H
    // 3. Tests post-increment for FSR0, FSR1, FSR2
    // 4. Tests post-decrement for FSR0, FSR1, FSR2
    // 5. Tests pre-increment for FSR0, FSR1, FSR2

    // We'll use a combination of LFSR, MOVLW, MOVWF, MOVLB, and
    // indirect addressing instructions.

    // Let's start building the test program.

    // We need to know the exact instruction encoding for ae18_core.
    // Since we don't have the RTL, we'll use standard PIC18 encoding
    // and hope it's compatible. If not, we'll need to adjust.

    // Standard PIC18 instruction encodings:
    // MOVLW k:     0000 1110 kkkk kkkk
    // MOVWF f:     0110 111a aaaa aaaa  (a = access bank bit)
    // MOVLB k:     0000 0001 0000 kkkk
    // LFSR f,k:    1110 1110 00ff kkkk kkkk (first word: upper 4 bits of k)
    //              1111 0000 kkkk kkkk (second word: lower 8 bits of k)
    // MOVF f,d:    0101 00da aaaa aaaa  (d=0: WREG, d=1: file)
    // MOVFF fs,fd: 1100 ffff ffff ffff (fs source)
    //              1111 ffff ffff ffff (fd destination)
    // CLRF f:      0110 101a aaaa aaaa
    // INCF f,d:    0010 10da aaaa aaaa
    // DECF f,d:    0000 01da aaaa aaaa
    // ADDWF f,d:   0010 01da aaaa aaaa
    // SUBWF f,d:   0101 11da aaaa aaaa
    // ANDWF f,d:   0001 01da aaaa aaaa
    // IORWF f,d:   0001 00da aaaa aaaa
    // XORWF f,d:   0001 10da aaaa aaaa
    // MULWF f:     0000 001a aaaa aaaa
    // MOVLW k:     0000 1110 kkkk kkkk
    // RETLW k:     0000 1100 kkkk kkkk
    // GOTO k:      1110 1111 kkkk kkkk (first word)
    //              1111 kkkk kkkk kkkk (second word)
    // CALL k:      1110 1100 kkkk kkkk (first word)
    //              1111 kkkk kkkk kkkk (second word)
    // RETURN:      0000 0000 0001 0010
    // NOP:         0000 0000 0000 0000

    // For indirect addressing:
    // To read from INDF0 (0xFFEF): MOVF 0xFEF, W (if BSR=0xF, file=0xEF)
    // To write to INDF0: MOVWF 0xFEF
    // To read from POSTINC0 (0xFFEE): MOVF 0xFEE, W
    // To write to POSTINC0: MOVWF 0xFEE
    // etc.

    // Let's create the test program.

    // We'll place the program starting at address 0x0000.
    // The core will execute instructions sequentially.

    // Test program structure:
    // 0x0000: Initialization (set BSR to 0xF for SFR access)
    // 0x0002: Test LFSR FSR0
    // 0x0006: Test LFSR FSR1
    // 0x000A: Test LFSR FSR2
    // 0x000E: Test direct write to FSR0H
    // 0x0012: Test direct write to FSR1L
    // 0x0016: Test direct write to FSR2H
    // 0x001A: Test FSR0 post-increment
    // 0x0020: Test FSR1 post-increment
    // 0x0026: Test FSR2 post-increment
    // 0x002C: Test FSR0 post-decrement
    // 0x0032: Test FSR1 post-decrement
    // 0x0038: Test FSR2 post-decrement
    // 0x003E: Test FSR0 pre-increment
    // 0x0044: Test FSR1 pre-increment
    // 0x004A: Test FSR2 pre-increment
    // 0x0050: End of test (infinite loop or done indicator)

    // For verification, we'll monitor the data bus writes to specific
    // data memory locations that we set up as "result" locations.
    // The test program will write results to these locations.

    // Let's define result locations in data memory:
    localparam [DSIZ-1:0] RESULT_BASE = 12'h100;
    // RESULT_BASE + 0: Test result 0
    // RESULT_BASE + 1: Test result 1
    // etc.

    // We'll create a program that:
    // 1. Sets up FSRs using LFSR
    // 2. Uses indirect addressing to read/write data
    // 3. Stores results to RESULT_BASE area
    // 4. Signals completion by writing a specific value

    // Let's build the program using standard PIC18 instructions.

    // We'll use a simpler verification approach:
    // Monitor the data bus for writes to specific SFRs and data memory locations.
    // The testbench will track expected values and compare.

    // Actually, let's use an even simpler approach:
    // We'll create a program that performs the operations, and we'll
    // verify by monitoring the data bus transactions.

    // For each test case, the program will:
    // 1. Set up initial conditions
    // 2. Perform the operation
    // 3. Write the result to a known data memory location
    // 4. Move to next test

    // The testbench will:
    // 1. Load the program into instruction memory
    // 2. Initialize data memory
    // 3. Run the core
    // 4. Monitor data bus writes to result locations
    // 5. Compare with expected values

    // Let's implement this.

    // First, define the program memory addresses for each test:
    localparam [ISIZ-1:0] PROG_START = 20'h00000;
    localparam [ISIZ-1:0] PROG_LFSR_FSR0 = 20'h00000;
    localparam [ISIZ-1:0] PROG_LFSR_FSR1 = 20'h00008;
    localparam [ISIZ-1:0] PROG_LFSR_FSR2 = 20'h00010;
    localparam [ISIZ-1:0] PROG_WRITE_FSR0H = 20'h00018;
    localparam [ISIZ-1:0] PROG_WRITE_FSR1L = 20'h00020;
    localparam [ISIZ-1:0] PROG_WRITE_FSR2H = 20'h00028;
    localparam [ISIZ-1:0] PROG_POSTINC0 = 20'h00030;
    localparam [ISIZ-1:0] PROG_POSTINC1 = 20'h00040;
    localparam [ISIZ-1:0] PROG_POSTINC2 = 20'h00050;
    localparam [ISIZ-1:0] PROG_POSTDEC0 = 20'h00060;
    localparam [ISIZ-1:0] PROG_POSTDEC1 = 20'h00070;
    localparam [ISIZ-1:0] PROG_POSTDEC2 = 20'h00080;
    localparam [ISIZ-1:0] PROG_PREINC0 = 20'h00090;
    localparam [ISIZ-1:0] PROG_PREINC1 = 20'h000A0;
    localparam [ISIZ-1:0] PROG_PREINC2 = 20'h000B0;
    localparam [ISIZ-1:0] PROG_DONE = 20'h000C0;

    // Result addresses in data memory
    localparam [DSIZ-1:0] RES_LFSR_FSR0L = 12'h200;
    localparam [DSIZ-1:0] RES_LFSR_FSR0H = 12'h201;
    localparam [DSIZ-1:0] RES_LFSR_FSR1L = 12'h202;
    localparam [DSIZ-1:0] RES_LFSR_FSR1H = 12'h203;
    localparam [DSIZ-1:0] RES_LFSR_FSR2L = 12'h204;
    localparam [DSIZ-1:0] RES_LFSR_FSR2H = 12'h205;
    localparam [DSIZ-1:0] RES_WRITE_FSR0H = 12'h206;
    localparam [DSIZ-1:0] RES_WRITE_FSR1L = 12'h207;
    localparam [DSIZ-1:0] RES_WRITE_FSR2H = 12'h208;
    localparam [DSIZ-1:0] RES_POSTINC0_VAL = 12'h210;
    localparam [DSIZ-1:0] RES_POSTINC0_FSR = 12'h211;
    localparam [DSIZ-1:0] RES_POSTINC1_VAL = 12'h212;
    localparam [DSIZ-1:0] RES_POSTINC1_FSR = 12'h213;
    localparam [DSIZ-1:0] RES_POSTINC2_VAL = 12'h214;
    localparam [DSIZ-1:0] RES_POSTINC2_FSR = 12'h215;
    localparam [DSIZ-1:0] RES_POSTDEC0_VAL = 12'h220;
    localparam [DSIZ-1:0] RES_POSTDEC0_FSR = 12'h221;
    localparam [DSIZ-1:0] RES_POSTDEC1_VAL = 12'h222;
    localparam [DSIZ-1:0] RES_POSTDEC1_FSR = 12'h223;
    localparam [DSIZ-1:0] RES_POSTDEC2_VAL = 12'h224;
    localparam [DSIZ-1:0] RES_POSTDEC2_FSR = 12'h225;
    localparam [DSIZ-1:0] RES_PREINC0_VAL = 12'h230;
    localparam [DSIZ-1:0] RES_PREINC0_FSR = 12'h231;
    localparam [DSIZ-1:0] RES_PREINC1_VAL = 12'h232;
    localparam [DSIZ-1:0] RES_PREINC1_FSR = 12'h233;
    localparam [DSIZ-1:0] RES_PREINC2_VAL = 12'h234;
    localparam [DSIZ-1:0] RES_PREINC2_FSR = 12'h235;
    localparam [DSIZ-1:0] RES_DONE = 12'h2FF;

    // Test data values
    localparam [7:0] TEST_FSR0L_LFSR = 8'h34;
    localparam [7:0] TEST_FSR0H_LFSR = 8'h12;
    localparam [7:0] TEST_FSR1L_LFSR = 8'h78;
    localparam [7:0] TEST_FSR1H_LFSR = 8'h56;
    localparam [7:0] TEST_FSR2L_LFSR = 8'hBC;
    localparam [7:0] TEST_FSR2H_LFSR = 8'h9A;
    localparam [7:0] TEST_FSR0H_WRITE = 8'hA5;
    localparam [7:0] TEST_FSR1L_WRITE = 8'h5A;
    localparam [7:0] TEST_FSR2H_WRITE = 8'h3C;

    // Build LFSR instruction pair
    function automatic void add_lfsr_instr(logic [ISIZ-1:0] addr, logic [1:0] fsr, logic [11:0] value);
        // LFSR first word: 1110 1110 00ff kkkk (kkkk = value[11:8])
        // LFSR second word: 1111 0000 kkkk kkkk (kkkk kkkk = value[7:0])
        instr_mem[addr] = {8'hEE, 2'b00, fsr, value[11:8]};
        instr_mem[addr+1] = {8'hF0, value[7:0]};
    endfunction

    // Build MOVLW instruction
    function automatic logic [15:0] build_movlw_instr(logic [7:0] k);
        return {8'h0E, k};
    endfunction

    // Build MOVWF instruction (using access bank, a=0)
    function automatic logic [15:0] build_movwf_instr(logic [7:0] f);
        return {7'h6E, 1'b0, f};
    endfunction

    // Build MOVLB instruction
    function automatic logic [15:0] build_movlb_instr(logic [3:0] k);
        return {12'h010, k};
    endfunction

    // Build MOVF instruction (read file to WREG, d=0)
    function automatic logic [15:0] build_movf_w_instr(logic [7:0] f);
        return {6'h50, 1'b0, 1'b0, f}; // 0101 0000 aaaa aaaa (d=0 for WREG)
    endfunction

    // Build MOVFF instruction (move file to file)
    function automatic void add_movff_instr(logic [ISIZ-1:0] addr, logic [11:0] fs, logic [11:0] fd);
        instr_mem[addr] = {4'hC, fs};
        instr_mem[addr+1] = {4'hF, fd};
    endfunction

    // Build GOTO instruction
    function automatic void add_goto_instr(logic [ISIZ-1:0] addr, logic [19:0] target);
        instr_mem[addr] = {4'hE, 1'b1, target[19:8]}; // Actually GOTO: 1110 1111 kkkk kkkk (kkkk kkkk = upper 8 bits of 20-bit address)
        instr_mem[addr+1] = {4'hF, target[7:0]}; // 1111 kkkk kkkk kkkk (lower 8 bits)
    endfunction

    // Build NOP
    function automatic logic [15:0] build_nop();
        return 16'h0000;
    endfunction

    // Build RETURN
    function automatic logic [15:0] build_return();
        return 16'h0012;
    endfunction

    // Build CLRF instruction
    function automatic logic [15:0] build_clrf_instr(logic [7:0] f);
        return {7'h6A, 1'b0, f}; // 0110 1010 aaaa aaaa (a=0 for access bank)
    endfunction

    // Build INCF instruction (increment file, store in WREG, d=0)
    function automatic logic [15:0] build_incf_w_instr(logic [7:0] f);
        return {6'h28, 1'b0, 1'b0, f}; // 0010 1000 aaaa aaaa (d=0 for WREG)
    endfunction

    // Build DECF instruction (decrement file, store in WREG, d=0)
    function automatic logic [15:0] build_decf_w_instr(logic [7:0] f);
        return {6'h04, 1'b0, 1'b0, f}; // 0000 0100 aaaa aaaa (d=0 for WREG)
    endfunction

    // Build MOVF instruction with d=1 (store back to file)
    function automatic logic [15:0] build_movf_f_instr(logic [7:0] f);
        return {6'h50, 1'b0, 1'b1, f}; // 0101 0001 aaaa aaaa (d=1 for file)
    endfunction

    // Build ADDWF instruction (add WREG to file, store in WREG, d=0)
    function automatic logic [15:0] build_addwf_w_instr(logic [7:0] f);
        return {6'h24, 1'b0, 1'b0, f}; // 0010 0100 aaaa aaaa (d=0 for WREG)
    endfunction

    // SFR low address bytes (for MOVWF/MOVF with BSR=0xF)
    localparam [7:0] SFR_FSR0L = 8'hE9;
    localparam [7:0] SFR_FSR0H = 8'hEA;
    localparam [7:0] SFR_FSR1L = 8'hE1;
    localparam [7:0] SFR_FSR1H = 8'hE2;
    localparam [7:0] SFR_FSR2L = 8'hD9;
    localparam [7:0] SFR_FSR2H = 8'hDA;
    localparam [7:0] SFR_WREG  = 8'hE8;
    localparam [7:0] SFR_BSR   = 8'hE0;
    localparam [7:0] SFR_STATUS = 8'hD8;
    localparam [7:0] SFR_INDF0 = 8'hEF;
    localparam [7:0] SFR_POSTINC0 = 8'hEE;
    localparam [7:0] SFR_POSTDEC0 = 8'hED;
    localparam [7:0] SFR_PREINC0 = 8'hEC;
    localparam [7:0] SFR_PLUSW0 = 8'hEB;
    localparam [7:0] SFR_INDF1 = 8'hE7;
    localparam [7:0] SFR_POSTINC1 = 8'hE6;
    localparam [7:0] SFR_POSTDEC1 = 8'hE5;
    localparam [7:0] SFR_PREINC1 = 8'hE4;
    localparam [7:0] SFR_PLUSW1 = 8'hE3;
    localparam [7:0] SFR_INDF2 = 8'hDF;
    localparam [7:0] SFR_POSTINC2 = 8'hDE;
    localparam [7:0] SFR_POSTDEC2 = 8'hDD;
    localparam [7:0] SFR_PREINC2 = 8'hDC;
    localparam [7:0] SFR_PLUSW2 = 8'hDB;

    // Data memory addresses for test data
    localparam [DSIZ-1:0] DATA_BASE = 12'h300;
    // We'll use DATA_BASE + 0, 1, 2, ... for test data storage

    // Task to load the complete test program
    task automatic load_test_program();
        integer i;
        // Clear instruction memory
        for (i = 0; i < (1<<ISIZ); i++) begin
            instr_mem[i] = 16'h0000; // NOP
        end

        // Clear data memory
        for (i = 0; i < (1<<DSIZ); i++) begin
            data_mem[i] = 8'h00;
        end

        // Initialize data memory with test patterns
        // We'll place known values at specific addresses for indirect access tests
        data_mem[12'h300] = 8'h11;
        data_mem[12'h301] = 8'h22;
        data_mem[12'h302] = 8'h33;
        data_mem[12'h303] = 8'h44;
        data_mem[12'h304] = 8'h55;
        data_mem[12'h305] = 8'h66;
        data_mem[12'h306] = 8'h77;
        data_mem[12'h307] = 8'h88;
        data_mem[12'h308] = 8'h99;
        data_mem[12'h309] = 8'hAA;
        data_mem[12'h30A] = 8'hBB;
        data_mem[12'h30B] = 8'hCC;
        data_mem[12'h30C] = 8'hDD;
        data_mem[12'h30D] = 8'hEE;
        data_mem[12'h30E] = 8'hFF;
        data_mem[12'h30F] = 8'h00;

        // ============================================
        // Test: LFSR FSR0
        // Load FSR0 with 0x1234
        // Then read back FSR0L and FSR0H and store to results
        // ============================================
        // Address 0x00: LFSR 0, 0x1234
        add_lfsr_instr(20'h00000, 2'b00, 12'h234); // FSR0 = 0x1234 (actually 12-bit: 0x234? No, LFSR loads 12-bit literal)
        // Wait, LFSR loads a 12-bit literal into the FSR. The FSR is 12 bits.
        // So LFSR 0, 0x234 loads FSR0 with 0x234.
        // But the specification says FSRs can be loaded via LFSR instruction.
        // Let's use 12-bit values for LFSR.
        // Actually, looking at the DUT parameters, FSRs are likely 12-bit (DSIZ=12).
        // So LFSR loads a 12-bit value into the FSR.

        // Let's redesign: LFSR loads 12-bit value into FSR.
        // FSR0L is the lower 8 bits, FSR0H is the upper 4 bits (in lower nibble).

        // Test LFSR FSR0 with value 0x234
        // After LFSR, FSR0L should be 0x34, FSR0H should be 0x02
        // We'll read FSR0L and FSR0H using MOVF and store to results.

        // Program at 0x00000:
        // LFSR 0, 0x234
        add_lfsr_instr(20'h00000, 2'b00, 12'h234);
        // MOVLB 0xF (to access SFRs)
        instr_mem[20'h00002] = build_movlb_instr(4'hF);
        // MOVF FSR0L, W (read FSR0L to WREG)
        instr_mem[20'h00003] = build_movf_w_instr(SFR_FSR0L);
        // MOVWF RES_LFSR_FSR0L (store to result location)
        instr_mem[20'h00004] = build_movwf_instr(RES_LFSR_FSR0L[7:0]);
        // MOVF FSR0H, W
        instr_mem[20'h00005] = build_movf_w_instr(SFR_FSR0H);
        // MOVWF RES_LFSR_FSR0H
        instr_mem[20'h00006] = build_movwf_instr(RES_LFSR_FSR0H[7:0]);
        // GOTO PROG_LFSR_FSR1
        add_goto_instr(20'h00007, PROG_LFSR_FSR1);

        // ============================================
        // Test: LFSR FSR1
        // Load FSR1 with 0x567
        // ============================================
        add_lfsr_instr(PROG_LFSR_FSR1, 2'b01, 12'h567);
        instr_mem[PROG_LFSR_FSR1+2] = build_movlb_instr(4'hF);
        instr_mem[PROG_LFSR_FSR1+3] = build_movf_w_instr(SFR_FSR1L);
        instr_mem[PROG_LFSR_FSR1+4] = build_movwf_instr(RES_LFSR_FSR1L[7:0]);
        instr_mem[PROG_LFSR_FSR1+5] = build_movf_w_instr(SFR_FSR1H);
        instr_mem[PROG_LFSR_FSR1+6] = build_movwf_instr(RES_LFSR_FSR1H[7:0]);
        add_goto_instr(PROG_LFSR_FSR1+7, PROG_LFSR_FSR2);

        // ============================================
        // Test: LFSR FSR2
        // Load FSR2 with 0x9AB
        // ============================================
        add_lfsr_instr(PROG_LFSR_FSR2, 2'b10, 12'h9AB);
        instr_mem[PROG_LFSR_FSR2+2] = build_movlb_instr(4'hF);
        instr_mem[PROG_LFSR_FSR2+3] = build_movf_w_instr(SFR_FSR2L);
        instr_mem[PROG_LFSR_FSR2+4] = build_movwf_instr(RES_LFSR_FSR2L[7:0]);
        instr_mem[PROG_LFSR_FSR2+5] = build_movf_w_instr(SFR_FSR2H);
        instr_mem[PROG_LFSR_FSR2+6] = build_movwf_instr(RES_LFSR_FSR2H[7:0]);
        add_goto_instr(PROG_LFSR_FSR2+7, PROG_WRITE_FSR0H);

        // ============================================
        // Test: Write to FSR0H directly via SFR
        // Write 0xA5 to FSR0H
        // ============================================
        instr_mem[PROG_WRITE_FSR0H] = build_movlb_instr(4'hF);
        instr_mem[PROG_WRITE_FSR0H+1] = build_movlw_instr(TEST_FSR0H_WRITE);
        instr_mem[PROG_WRITE_FSR0H+2] = build_movwf_instr(SFR_FSR0H);
        // Read back and store
        instr_mem[PROG_WRITE_FSR0H+3] = build_movf_w_instr(SFR_FSR0H);
        instr_mem[PROG_WRITE_FSR0H+4] = build_movwf_instr(RES_WRITE_FSR0H[7:0]);
        add_goto_instr(PROG_WRITE_FSR0H+5, PROG_WRITE_FSR1L);

        // ============================================
        // Test: Write to FSR1L directly via SFR
        // Write 0x5A to FSR1L
        // ============================================
        instr_mem[PROG_WRITE_FSR1L] = build_movlb_instr(4'hF);
        instr_mem[PROG_WRITE_FSR1L+1] = build_movlw_instr(TEST_FSR1L_WRITE);
        instr_mem[PROG_WRITE_FSR1L+2] = build_movwf_instr(SFR_FSR1L);
        instr_mem[PROG_WRITE_FSR1L+3] = build_movf_w_instr(SFR_FSR1L);
        instr_mem[PROG_WRITE_FSR1L+4] = build_movwf_instr(RES_WRITE_FSR1L[7:0]);
        add_goto_instr(PROG_WRITE_FSR1L+5, PROG_WRITE_FSR2H);

        // ============================================
        // Test: Write to FSR2H directly via SFR
        // Write 0x3C to FSR2H
        // ============================================
        instr_mem[PROG_WRITE_FSR2H] = build_movlb_instr(4'hF);
        instr_mem[PROG_WRITE_FSR2H+1] = build_movlw_instr(TEST_FSR2H_WRITE);
        instr_mem[PROG_WRITE_FSR2H+2] = build_movwf_instr(SFR_FSR2H);
        instr_mem[PROG_WRITE_FSR2H+3] = build_movf_w_instr(SFR_FSR2H);
        instr_mem[PROG_WRITE_FSR2H+4] = build_movwf_instr(RES_WRITE_FSR2H[7:0]);
        add_goto_instr(PROG_WRITE_FSR2H+5, PROG_POSTINC0);

        // ============================================
        // Test: FSR0 Post-increment
        // Set FSR0 to 0x300
        // Read from POSTINC0 (should read from 0x300, then FSR0 becomes 0x301)
        // Store read value and new FSR0L
        // ============================================
        // Set FSR0 to 0x300 using LFSR
        add_lfsr_instr(PROG_POSTINC0, 2'b00, 12'h300);
        instr_mem[PROG_POSTINC0+2] = build_movlb_instr(4'hF);
        // Read from POSTINC0 to WREG
        instr_mem[PROG_POSTINC0+3] = build_movf_w_instr(SFR_POSTINC0);
        // Store read value
        instr_mem[PROG_POSTINC0+4] = build_movwf_instr(RES_POSTINC0_VAL[7:0]);
        // Read FSR0L to WREG
        instr_mem[PROG_POSTINC0+5] = build_movf_w_instr(SFR_FSR0L);
        // Store FSR0L
        instr_mem[PROG_POSTINC0+6] = build_movwf_instr(RES_POSTINC0_FSR[7:0]);
        add_goto_instr(PROG_POSTINC0+7, PROG_POSTINC1);

        // ============================================
        // Test: FSR1 Post-increment
        // Set FSR1 to 0x305
        // Read from POSTINC1
        // ============================================
        add_lfsr_instr(PROG_POSTINC1, 2'b01, 12'h305);
        instr_mem[PROG_POSTINC1+2] = build_movlb_instr(4'hF);
        instr_mem[PROG_POSTINC1+3] = build_movf_w_instr(SFR_POSTINC1);
        instr_mem[PROG_POSTINC1+4] = build_movwf_instr(RES_POSTINC1_VAL[7:0]);
        instr_mem[PROG_POSTINC1+5] = build_movf_w_instr(SFR_FSR1L);
        instr_mem[PROG_POSTINC1+6] = build_movwf_instr(RES_POSTINC1_FSR[7:0]);
        add_goto_instr(PROG_POSTINC1+7, PROG_POSTINC2);

        // ============================================
        // Test: FSR2 Post-increment
        // Set FSR2 to 0x30A
        // Read from POSTINC2
        // ============================================
        add_lfsr_instr(PROG_POSTINC2, 2'b10, 12'h30A);
        instr_mem[PROG_POSTINC2+2] = build_movlb_instr(4'hF);
        instr_mem[PROG_POSTINC2+3] = build_movf_w_instr(SFR_POSTINC2);
        instr_mem[PROG_POSTINC2+4] = build_movwf_instr(RES_POSTINC2_VAL[7:0]);
        instr_mem[PROG_POSTINC2+5] = build_movf_w_instr(SFR_FSR2L);
        instr_mem[PROG_POSTINC2+6] = build_movwf_instr(RES_POSTINC2_FSR[7:0]);
        add_goto_instr(PROG_POSTINC2+7, PROG_POSTDEC0);

        // ============================================
        // Test: FSR0 Post-decrement
        // Set FSR0 to 0x304
        // Read from POSTDEC0 (should read from 0x304, then FSR0 becomes 0x303)
        // ============================================
        add_lfsr_instr(PROG_POSTDEC0, 2'b00, 12'h304);
        instr_mem[PROG_POSTDEC0+2] = build_movlb_instr(4'hF);
        instr_mem[PROG_POSTDEC0+3] = build_movf_w_instr(SFR_POSTDEC0);
        instr_mem[PROG_POSTDEC0+4] = build_movwf_instr(RES_POSTDEC0_VAL[7:0]);
        instr_mem[PROG_POSTDEC0+5] = build_movf_w_instr(SFR_FSR0L);
        instr_mem[PROG_POSTDEC0+6] = build_movwf_instr(RES_POSTDEC0_FSR[7:0]);
        add_goto_instr(PROG_POSTDEC0+7, PROG_POSTDEC1);

        // ============================================
        // Test: FSR1 Post-decrement
        // Set FSR1 to 0x309
        // Read from POSTDEC1
        // ============================================
        add_lfsr_instr(PROG_POSTDEC1, 2'b01, 12'h309);
        instr_mem[PROG_POSTDEC1+2] = build_movlb_instr(4'hF);
        instr_mem[PROG_POSTDEC1+3] = build_movf_w_instr(SFR_POSTDEC1);
        instr_mem[PROG_POSTDEC1+4] = build_movwf_instr(RES_POSTDEC1_VAL[7:0]);
        instr_mem[PROG_POSTDEC1+5] = build_movf_w_instr(SFR_FSR1L);
        instr_mem[PROG_POSTDEC1+6] = build_movwf_instr(RES_POSTDEC1_FSR[7:0]);
        add_goto_instr(PROG_POSTDEC1+7, PROG_POSTDEC2);

        // ============================================
        // Test: FSR2 Post-decrement
        // Set FSR2 to 0x30E
        // Read from POSTDEC2
        // ============================================
        add_lfsr_instr(PROG_POSTDEC2, 2'b10, 12'h30E);
        instr_mem[PROG_POSTDEC2+2] = build_movlb_instr(4'hF);
        instr_mem[PROG_POSTDEC2+3] = build_movf_w_instr(SFR_POSTDEC2);
        instr_mem[PROG_POSTDEC2+4] = build_movwf_instr(RES_POSTDEC2_VAL[7:0]);
        instr_mem[PROG_POSTDEC2+5] = build_movf_w_instr(SFR_FSR2L);
        instr_mem[PROG_POSTDEC2+6] = build_movwf_instr(RES_POSTDEC2_FSR[7:0]);
        add_goto_instr(PROG_POSTDEC2+7, PROG_PREINC0);

        // ============================================
        // Test: FSR0 Pre-increment
        // Set FSR0 to 0x302
        // Read from PREINC0 (FSR0 becomes 0x303, then read from 0x303)
        // ============================================
        add_lfsr_instr(PROG_PREINC0, 2'b00, 12'h302);
        instr_mem[PROG_PREINC0+2] = build_movlb_instr(4'hF);
        instr_mem[PROG_PREINC0+3] = build_movf_w_instr(SFR_PREINC0);
        instr_mem[PROG_PREINC0+4] = build_movwf_instr(RES_PREINC0_VAL[7:0]);
        instr_mem[PROG_PREINC0+5] = build_movf_w_instr(SFR_FSR0L);
        instr_mem[PROG_PREINC0+6] = build_movwf_instr(RES_PREINC0_FSR[7:0]);
        add_goto_instr(PROG_PREINC0+7, PROG_PREINC1);

        // ============================================
        // Test: FSR1 Pre-increment
        // Set FSR1 to 0x307
        // Read from PREINC1
        // ============================================
        add_lfsr_instr(PROG_PREINC1, 2'b01, 12'h307);
        instr_mem[PROG_PREINC1+2] = build_movlb_instr(4'hF);
        instr_mem[PROG_PREINC1+3] = build_movf_w_instr(SFR_PREINC1);
        instr_mem[PROG_PREINC1+4] = build_movwf_instr(RES_PREINC1_VAL[7:0]);
        instr_mem[PROG_PREINC1+5] = build_movf_w_instr(SFR_FSR1L);
        instr_mem[PROG_PREINC1+6] = build_movwf_instr(RES_PREINC1_FSR[7:0]);
        add_goto_instr(PROG_PREINC1+7, PROG_PREINC2);

        // ============================================
        // Test: FSR2 Pre-increment
        // Set FSR2 to 0x30C
        // Read from PREINC2
        // ============================================
        add_lfsr_instr(PROG_PREINC2, 2'b10, 12'h30C);
        instr_mem[PROG_PREINC2+2] = build_movlb_instr(4'hF);
        instr_mem[PROG_PREINC2+3] = build_movf_w_instr(SFR_PREINC2);
        instr_mem[PROG_PREINC2+4] = build_movwf_instr(RES_PREINC2_VAL[7:0]);
        instr_mem[PROG_PREINC2+5] = build_movf_w_instr(SFR_FSR2L);
        instr_mem[PROG_PREINC2+6] = build_movwf_instr(RES_PREINC2_FSR[7:0]);

        // ============================================
        // Done: Write 0xAA to RES_DONE and infinite loop
        // ============================================
        instr_mem[PROG_PREINC2+7] = build_movlb_instr(4'hF);
        instr_mem[PROG_PREINC2+8] = build_movlw_instr(8'hAA);
        instr_mem[PROG_PREINC2+9] = build_movwf_instr(RES_DONE[7:0]);
        // Infinite loop
        add_goto_instr(PROG_PREINC2+10, PROG_PREINC2+10);
    endtask

    // Task to check a result in data memory
    task automatic check_result(logic [DSIZ-1:0] addr, logic [7:0] expected, string test_name);
        if (data_mem[addr] !== expected) begin
            $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] %s: Expected 0x%02X at address 0x%03X, got 0x%02X",
                   test_name, expected, addr, data_mem[addr]);
        end else begin
            $display("PASS: %s: 0x%02X at address 0x%03X", test_name, expected, addr);
        end
    endtask

    // Main test procedure
    task automatic run_all_tests();
        // Load test program
        load_test_program();

        // Initialize expected state
        init_expected_state();

        // Apply reset
        do_reset();

        // Run the core until we see the done signal
        // We'll run for a maximum number of cycles and check periodically
        for (int cycle = 0; cycle < 5000; cycle++) begin
            @(posedge clk_i);
            handle_iwb();
            handle_dwb();

            // Check if done flag is set
            if (data_mem[RES_DONE] == 8'hAA) begin
                $display("Test program completed at cycle %0d", cycle);
                break;
            end
        end

        // Verify all results
        if (data_mem[RES_DONE] !== 8'hAA) begin
            $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] Test program did not complete (RES_DONE not set)");
        end

        // Check LFSR results
        check_result(RES_LFSR_FSR0L, 8'h34, "lfsr_fsr0: FSR0L");
        check_result(RES_LFSR_FSR0H, 8'h02, "lfsr_fsr0: FSR0H");
        check_result(RES_LFSR_FSR1L, 8'h67, "lfsr_fsr1: FSR1L");
        check_result(RES_LFSR_FSR1H, 8'h05, "lfsr_fsr1: FSR1H");
        check_result(RES_LFSR_FSR2L, 8'hAB, "lfsr_fsr2: FSR2L");
        check_result(RES_LFSR_FSR2H, 8'h09, "lfsr_fsr2: FSR2H");

        // Check direct write results
        check_result(RES_WRITE_FSR0H, TEST_FSR0H_WRITE, "write_fsr0h");
        check_result(RES_WRITE_FSR1L, TEST_FSR1L_WRITE, "write_fsr1l");
        check_result(RES_WRITE_FSR2H, TEST_FSR2H_WRITE, "write_fsr2h");

        // Check post-increment results
        // FSR0: started at 0x300, read POSTINC0 should return data at 0x300 (0x11), then FSR0 becomes 0x301
        check_result(RES_POSTINC0_VAL, 8'h11, "fsr0_postinc: read value");
        check_result(RES_POSTINC0_FSR, 8'h01, "fsr0_postinc: FSR0L after (should be 0x01, low byte of 0x301)");
        // FSR1: started at 0x305, read POSTINC1 should return data at 0x305 (0x66), then FSR1 becomes 0x306
        check_result(RES_POSTINC1_VAL, 8'h66, "fsr1_postinc: read value");
        check_result(RES_POSTINC1_FSR, 8'h06, "fsr1_postinc: FSR1L after (should be 0x06, low byte of 0x306)");
        // FSR2: started at 0x30A, read POSTINC2 should return data at 0x30A (0xBB), then FSR2 becomes 0x30B
        check_result(RES_POSTINC2_VAL, 8'hBB, "fsr2_postinc: read value");
        check_result(RES_POSTINC2_FSR, 8'h0B, "fsr2_postinc: FSR2L after (should be 0x0B, low byte of 0x30B)");

        // Check post-decrement results
        // FSR0: started at 0x304, read POSTDEC0 should return data at 0x304 (0x55), then FSR0 becomes 0x303
        check_result(RES_POSTDEC0_VAL, 8'h55, "fsr0_postdec: read value");
        check_result(RES_POSTDEC0_FSR, 8'h03, "fsr0_postdec: FSR0L after (should be 0x03, low byte of 0x303)");
        // FSR1: started at 0x309, read POSTDEC1 should return data at 0x309 (0xAA), then FSR1 becomes 0x308
        check_result(RES_POSTDEC1_VAL, 8'hAA, "fsr1_postdec: read value");
        check_result(RES_POSTDEC1_FSR, 8'h08, "fsr1_postdec: FSR1L after (should be 0x08, low byte of 0x308)");
        // FSR2: started at 0x30E, read POSTDEC2 should return data at 0x30E (0xFF), then FSR2 becomes 0x30D
        check_result(RES_POSTDEC2_VAL, 8'hFF, "fsr2_postdec: read value");
        check_result(RES_POSTDEC2_FSR, 8'h0D, "fsr2_postdec: FSR2L after (should be 0x0D, low byte of 0x30D)");

        // Check pre-increment results
        // FSR0: started at 0x302, read PREINC0: FSR0 becomes 0x303, then read from 0x303 (0x44)
        check_result(RES_PREINC0_VAL, 8'h44, "fsr0_preinc: read value");
        check_result(RES_PREINC0_FSR, 8'h03, "fsr0_preinc: FSR0L after (should be 0x03, low byte of 0x303)");
        // FSR1: started at 0x307, read PREINC1: FSR1 becomes 0x308, then read from 0x308 (0x99)
        check_result(RES_PREINC1_VAL, 8'h99, "fsr1_preinc: read value");
        check_result(RES_PREINC1_FSR, 8'h08, "fsr1_preinc: FSR1L after (should be 0x08, low byte of 0x308)");
        // FSR2: started at 0x30C, read PREINC2: FSR2 becomes 0x30D, then read from 0x30D (0xEE)
        check_result(RES_PREINC2_VAL, 8'hEE, "fsr2_preinc: read value");
        check_result(RES_PREINC2_FSR, 8'h0D, "fsr2_preinc: FSR2L after (should be 0x0D, low byte of 0x30D)");

        $display("PASS: [REQ_FSR_OPERATIONS]");
        $finish;
    endtask

    // Initial block
    initial begin
        clk_i = 1'b0;
        rst_i = 1'b1;
        int_i = 2'b00;
        inte_i = 2'b00;
        iwb_ack_i = 1'b0;
        dwb_ack_i = 1'b0;
        iwb_dat_i = 16'h0000;
        dwb_dat_i = 8'h00;

        // Initialize memories
        for (int i = 0; i < (1<<ISIZ); i++) begin
            instr_mem[i] = 16'h0000;
        end
        for (int i = 0; i < (1<<DSIZ); i++) begin
            data_mem[i] = 8'h00;
        end

        // Run all tests
        run_all_tests();
    end

endmodule
