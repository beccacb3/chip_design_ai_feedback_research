// Testbench for REQ_MULTIPLY: 8x8 unsigned multiplication
// Tests multiply_operation, write_prodh, write_prodl,
// multiply_zero_operand, multiply_nonzero_operands, multiply_maximum_operands

`timescale 1ns / 1ps

module tb_REQ_MULTIPLY;

    // DUT parameters
    localparam ISIZ = 20;
    localparam DSIZ = 12;
    localparam WSIZ = 16;

    // DUT signals
    logic                clk_i;
    logic                rst_i;
    logic [15:0]         iwb_dat_i;
    logic                iwb_ack_i;
    logic [7:0]          dwb_dat_i;
    logic                dwb_ack_i;
    logic [1:0]          int_i;
    logic [7:6]          inte_i;

    logic                wb_clk_o;
    logic                wb_rst_o;
    logic [ISIZ-1:0]     iwb_adr_o;
    logic [15:0]         iwb_dat_o;
    logic                iwb_stb_o;
    logic                iwb_we_o;
    logic [1:0]          iwb_sel_o;
    logic [DSIZ-1:0]     dwb_adr_o;
    logic [7:0]          dwb_dat_o;
    logic                dwb_stb_o;
    logic                dwb_we_o;

    // SFR addresses (from DUT parameters)
    localparam [15:0] aPRODL  = 16'hFFF3;
    localparam [15:0] aPRODH  = 16'hFFF4;
    localparam [15:0] aWREG   = 16'hFFE8;
    localparam [15:0] aSTATUS = 16'hFFD8;
    localparam [15:0] aBSR    = 16'hFFE0;
    localparam [15:0] aFSR0L  = 16'hFFE9;
    localparam [15:0] aFSR0H  = 16'hFFEA;
    localparam [15:0] aPCL    = 16'hFFF9;
    localparam [15:0] aPCLATH = 16'hFFFA;
    localparam [15:0] aPCLATU = 16'hFFFB;
    localparam [15:0] aSTKPTR = 16'hFFFC;
    localparam [15:0] aTOSL   = 16'hFFFD;
    localparam [15:0] aTOSH   = 16'hFFFE;
    localparam [15:0] aTOSU   = 16'hFFFF;

    // Instruction opcodes
    localparam [3:0] MXALU_MUL = 4'hF;

    // FSM states
    localparam [3:0] FSM_RUN   = 4'h0;
    localparam [3:0] FSM_ISRL  = 4'h1;
    localparam [3:0] FSM_ISRH  = 4'h2;
    localparam [3:0] FSM_SLEEP = 4'h3;

    // FSM Q states
    localparam [1:0] FSM_Q0 = 2'h0;
    localparam [1:0] FSM_Q1 = 2'h1;
    localparam [1:0] FSM_Q2 = 2'h2;
    localparam [1:0] FSM_Q3 = 2'h3;

    // Memory models
    logic [15:0] i_mem [0:((1<<ISIZ)-1)];
    logic [7:0]  d_mem [0:((1<<DSIZ)-1)];

    // Expected values for self-checking
    logic [7:0]  expected_prodl;
    logic [7:0]  expected_prodh;

    // Clock generation
    always #5 clk_i = ~clk_i;

    // DUT instantiation
    ae18_core #(
        .ISIZ(ISIZ),
        .DSIZ(DSIZ),
        .WSIZ(WSIZ)
    ) dut (
        .wb_clk_o  (wb_clk_o),
        .wb_rst_o  (wb_rst_o),
        .iwb_adr_o (iwb_adr_o),
        .iwb_dat_o (iwb_dat_o),
        .iwb_stb_o (iwb_stb_o),
        .iwb_we_o  (iwb_we_o),
        .iwb_sel_o (iwb_sel_o),
        .dwb_adr_o (dwb_adr_o),
        .dwb_dat_o (dwb_dat_o),
        .dwb_stb_o (dwb_stb_o),
        .dwb_we_o  (dwb_we_o),
        .iwb_dat_i (iwb_dat_i),
        .iwb_ack_i (iwb_ack_i),
        .dwb_dat_i (dwb_dat_i),
        .dwb_ack_i (dwb_ack_i),
        .int_i     (int_i),
        .inte_i    (inte_i),
        .clk_i     (clk_i),
        .rst_i     (rst_i)
    );

    // Instruction memory response
    always_comb begin
        iwb_dat_i = i_mem[iwb_adr_o];
    end

    // Data memory response
    always_comb begin
        dwb_dat_i = d_mem[dwb_adr_o];
    end

    // Wishbone acknowledgment
    always_ff @(posedge clk_i) begin
        iwb_ack_i <= iwb_stb_o;
        dwb_ack_i <= dwb_stb_o;
    end

    // Data memory write handling
    always_ff @(posedge clk_i) begin
        if (dwb_stb_o && dwb_we_o && dwb_ack_i) begin
            d_mem[dwb_adr_o] <= dwb_dat_o;
        end
    end

    // Task: Initialize the core and memory
    task automatic init_core();
        integer i;
        clk_i   = 0;
        rst_i   = 1;
        int_i   = 2'b00;
        inte_i  = 2'b00;
        iwb_ack_i = 0;
        dwb_ack_i = 0;

        // Clear instruction memory
        for (i = 0; i < (1<<ISIZ); i++) begin
            i_mem[i] = 16'h0000;
        end
        // Clear data memory
        for (i = 0; i < (1<<DSIZ); i++) begin
            d_mem[i] = 8'h00;
        end

        // Apply reset
        repeat(10) @(posedge clk_i);
        rst_i = 0;
        repeat(5) @(posedge clk_i);
    endtask

    // Task: Write a value to a data memory SFR address
    task automatic write_sfr(input [15:0] addr, input [7:0] data);
        // We need to execute a MOVWF or similar instruction to write to SFR.
        // The simplest way: load WREG with the value, then write to the SFR.
        // MOVLW <data>  -> opcode 0x0E <data>
        // MOVWF <addr>  -> opcode 0x6E <addr_low> <addr_high>
        // But we need to set up the BSR for banked access.
        // For addresses >= 0xFF80, we need BSR appropriately set.
        // Let's use a direct approach: pre-load instruction memory with
        // a sequence that writes to the SFR, then execute it.

        // We'll use a helper: write a small program to instruction memory
        // that performs the write, then let the core execute it.
        // Program:
        //   MOVLW <data>     ; WREG = data
        //   MOVWF <addr>     ; SFR[addr] = WREG
        //   GOTO $           ; infinite loop

        // MOVLW: 0000 1110 kkkk kkkk  -> 0x0Ekk
        // MOVWF: 0110 1110 0fff ffff  -> 0x6E, {1'b0, addr[6:0]}
        // GOTO:  1110 1111 kkkk kkkk  -> 0xEF, addr[7:0] (2-word instruction)
        // For simplicity, we'll use a single-word GOTO to self.

        // Note: MOVWF uses BSR to determine the full 12-bit address.
        // SFR addresses like PRODL (0xFFF3) are in bank 15 (BSR=15).
        // We need to set BSR first.

        // Program sequence:
        // 0x0000: MOVLW <BSR_value>  ; 0x0E <BSR>
        // 0x0001: MOVWF BSR         ; 0x6E 0x60 (BSR addr low = 0x60? Actually aBSR=0xFFE0, low 7 bits = 0x60)
        // 0x0002: MOVLW <data>
        // 0x0003: MOVWF <addr_low_7bits>
        // 0x0004: GOTO 0x0004

        // Wait, aBSR = 16'hFFE0. Low 7 bits of address = 7'b110_0000 = 0x60.
        // aPRODL = 16'hFFF3. Low 7 bits = 7'b111_0011 = 0x73.
        // aPRODH = 16'hFFF4. Low 7 bits = 7'b111_0100 = 0x74.
        // aWREG  = 16'hFFE8. Low 7 bits = 7'b110_1000 = 0x68.

        // But we need to be careful: the core fetches instructions from
        // instruction memory, not data memory. The SFR writes go through
        // the data Wishbone bus. Our data memory model captures writes.

        // Let's build the program:
        i_mem[0] = {8'h0E, 8'h0F};           // MOVLW 0x0F (BSR = 15 for SFR access)
        i_mem[1] = {8'h6E, 8'h60};           // MOVWF 0x60 (BSR low addr)
        i_mem[2] = {8'h0E, data};            // MOVLW <data>
        i_mem[3] = {8'h6E, addr[6:0]};       // MOVWF <addr_low>
        i_mem[4] = {8'hEF, 8'h04};           // GOTO 0x0004 (infinite loop)

        // Run enough cycles to execute these instructions
        // Each instruction takes multiple cycles (Q-states)
        // MOVLW: 1 cycle (4 Q-states)
        // MOVWF: 1 cycle (4 Q-states)
        // Total: ~4 instructions * 4 Q-states = 16 cycles + overhead
        repeat(100) @(posedge clk_i);
    endtask

    // Task: Read a value from a data memory SFR address
    task automatic read_sfr(input [15:0] addr, output [7:0] data);
        // Read the value from our data memory model directly
        // (since we track all writes)
        data = d_mem[addr];
    endtask

    // Task: Execute a multiply instruction (MULWF or MULLW)
    // MULLW: 0000 1101 kkkk kkkk  -> 0x0D <literal>
    //   Multiplies WREG by literal, result in PRODH:PRODL
    // MULWF: 0000 0011 0fff ffff  -> 0x03 <addr>
    //   Multiplies WREG by file register, result in PRODH:PRODL
    // We'll use MULLW for simplicity.

    task automatic execute_mullw(input [7:0] wreg_val, input [7:0] literal);
        // Set up WREG first
        write_sfr(aWREG, wreg_val);

        // Now execute MULLW <literal>
        // Program:
        // 0x0000: MULLW <literal>
        // 0x0001: GOTO 0x0001
        i_mem[0] = {8'h0D, literal};         // MULLW <literal>
        i_mem[1] = {8'hEF, 8'h01};           // GOTO 0x0001

        // Reset the core to start from address 0
        rst_i = 1;
        repeat(5) @(posedge clk_i);
        rst_i = 0;
        repeat(100) @(posedge clk_i);
    endtask

    // Task: Execute MULWF (multiply WREG by file register)
    task automatic execute_mulwf(input [7:0] wreg_val, input [7:0] file_val,
                                 input [15:0] file_addr);
        // First write the file register value to the target address
        write_sfr(file_addr, file_val);
        // Then set WREG
        write_sfr(aWREG, wreg_val);

        // Now execute MULWF <file_addr>
        // MULWF opcode: 0000 0011 0fff ffff -> 0x03, {1'b0, addr[6:0]}
        i_mem[0] = {8'h03, {1'b0, file_addr[6:0]}};  // MULWF <addr>
        i_mem[1] = {8'hEF, 8'h01};                    // GOTO 0x0001

        // Reset and run
        rst_i = 1;
        repeat(5) @(posedge clk_i);
        rst_i = 0;
        repeat(100) @(posedge clk_i);
    endtask

    // Task: Check PRODH and PRODL values
    task automatic check_prod(input [7:0] exp_prodh, input [7:0] exp_prodl);
        logic [7:0] actual_prodh;
        logic [7:0] actual_prodl;

        read_sfr(aPRODH, actual_prodh);
        read_sfr(aPRODL, actual_prodl);

        if (actual_prodh !== exp_prodh) begin
            $fatal(1, "FAIL: [REQ_MULTIPLY] PRODH mismatch. Expected: 0x%02h, Got: 0x%02h",
                   exp_prodh, actual_prodh);
        end
        if (actual_prodl !== exp_prodl) begin
            $fatal(1, "FAIL: [REQ_MULTIPLY] PRODL mismatch. Expected: 0x%02h, Got: 0x%02h",
                   exp_prodl, actual_prodl);
        end
    endtask

    // Task: Direct write to PRODH and PRODL via SFR addresses
    task automatic direct_write_prod(input [7:0] prodh_val, input [7:0] prodl_val);
        write_sfr(aPRODH, prodh_val);
        write_sfr(aPRODL, prodl_val);
    endtask

    // =====================================================================
    // Test: multiply_zero_operand
    // =====================================================================
    task automatic test_multiply_zero_operand();
        logic [7:0] wreg_val;
        logic [7:0] literal;
        logic [15:0] expected_product;

        $display("TEST: multiply_zero_operand");

        // Case 1: WREG = 0, literal = 0
        wreg_val = 8'h00;
        literal = 8'h00;
        expected_product = 16'h0000;
        execute_mullw(wreg_val, literal);
        check_prod(expected_product[15:8], expected_product[7:0]);

        // Case 2: WREG = 0, literal = 0x55
        wreg_val = 8'h00;
        literal = 8'h55;
        expected_product = 16'h0000;
        execute_mullw(wreg_val, literal);
        check_prod(expected_product[15:8], expected_product[7:0]);

        // Case 3: WREG = 0xAA, literal = 0
        wreg_val = 8'hAA;
        literal = 8'h00;
        expected_product = 16'h0000;
        execute_mullw(wreg_val, literal);
        check_prod(expected_product[15:8], expected_product[7:0]);

        $display("PASS: multiply_zero_operand");
    endtask

    // =====================================================================
    // Test: multiply_nonzero_operands
    // =====================================================================
    task automatic test_multiply_nonzero_operands();
        logic [7:0] wreg_val;
        logic [7:0] literal;
        logic [15:0] expected_product;

        $display("TEST: multiply_nonzero_operands");

        // Case 1: 3 * 5 = 15
        wreg_val = 8'h03;
        literal = 8'h05;
        expected_product = 16'h000F;
        execute_mullw(wreg_val, literal);
        check_prod(expected_product[15:8], expected_product[7:0]);

        // Case 2: 0x10 * 0x10 = 0x0100
        wreg_val = 8'h10;
        literal = 8'h10;
        expected_product = 16'h0100;
        execute_mullw(wreg_val, literal);
        check_prod(expected_product[15:8], expected_product[7:0]);

        // Case 3: 0x7F * 0x02 = 0x00FE
        wreg_val = 8'h7F;
        literal = 8'h02;
        expected_product = 16'h00FE;
        execute_mullw(wreg_val, literal);
        check_prod(expected_product[15:8], expected_product[7:0]);

        // Case 4: 0x0F * 0x0F = 0x00E1
        wreg_val = 8'h0F;
        literal = 8'h0F;
        expected_product = 16'h00E1;
        execute_mullw(wreg_val, literal);
        check_prod(expected_product[15:8], expected_product[7:0]);

        // Case 5: 0x12 * 0x34 = 0x03A8
        wreg_val = 8'h12;
        literal = 8'h34;
        expected_product = 16'h03A8;
        execute_mullw(wreg_val, literal);
        check_prod(expected_product[15:8], expected_product[7:0]);

        $display("PASS: multiply_nonzero_operands");
    endtask

    // =====================================================================
    // Test: multiply_maximum_operands
    // =====================================================================
    task automatic test_multiply_maximum_operands();
        logic [7:0] wreg_val;
        logic [7:0] literal;
        logic [15:0] expected_product;

        $display("TEST: multiply_maximum_operands");

        // Case 1: 0xFF * 0xFF = 0xFE01
        wreg_val = 8'hFF;
        literal = 8'hFF;
        expected_product = 16'hFE01;
        execute_mullw(wreg_val, literal);
        check_prod(expected_product[15:8], expected_product[7:0]);

        // Case 2: 0xFF * 0x01 = 0x00FF
        wreg_val = 8'hFF;
        literal = 8'h01;
        expected_product = 16'h00FF;
        execute_mullw(wreg_val, literal);
        check_prod(expected_product[15:8], expected_product[7:0]);

        // Case 3: 0x01 * 0xFF = 0x00FF
        wreg_val = 8'h01;
        literal = 8'hFF;
        expected_product = 16'h00FF;
        execute_mullw(wreg_val, literal);
        check_prod(expected_product[15:8], expected_product[7:0]);

        // Case 4: 0x80 * 0x02 = 0x0100
        wreg_val = 8'h80;
        literal = 8'h02;
        expected_product = 16'h0100;
        execute_mullw(wreg_val, literal);
        check_prod(expected_product[15:8], expected_product[7:0]);

        $display("PASS: multiply_maximum_operands");
    endtask

    // =====================================================================
    // Test: multiply_operation (MULWF variant)
    // =====================================================================
    task automatic test_multiply_operation();
        logic [7:0] wreg_val;
        logic [7:0] file_val;
        logic [15:0] file_addr;
        logic [15:0] expected_product;

        $display("TEST: multiply_operation (MULWF)");

        // Use a general purpose register in the access bank (bank 0)
        // For simplicity, use an address in the data memory space that
        // is not a special SFR. Let's use 0x0020 (a common GP register).
        // But we need to ensure BSR is set correctly for bank 0.
        // Actually, the access bank (0x000-0x07F) doesn't need BSR.
        // Let's use address 0x0020.

        file_addr = 16'h0020;

        // Case 1: WREG=0x05, file=0x03 -> product=0x000F
        wreg_val = 8'h05;
        file_val = 8'h03;
        expected_product = 16'h000F;
        execute_mulwf(wreg_val, file_val, file_addr);
        check_prod(expected_product[15:8], expected_product[7:0]);

        // Case 2: WREG=0x10, file=0x10 -> product=0x0100
        wreg_val = 8'h10;
        file_val = 8'h10;
        expected_product = 16'h0100;
        execute_mulwf(wreg_val, file_val, file_addr);
        check_prod(expected_product[15:8], expected_product[7:0]);

        // Case 3: WREG=0xFF, file=0xFF -> product=0xFE01
        wreg_val = 8'hFF;
        file_val = 8'hFF;
        expected_product = 16'hFE01;
        execute_mulwf(wreg_val, file_val, file_addr);
        check_prod(expected_product[15:8], expected_product[7:0]);

        $display("PASS: multiply_operation (MULWF)");
    endtask

    // =====================================================================
    // Test: write_prodh
    // =====================================================================
    task automatic test_write_prodh();
        logic [7:0] test_val;
        logic [7:0] read_val;

        $display("TEST: write_prodh");

        // Write 0x5A to PRODH
        test_val = 8'h5A;
        direct_write_prod(test_val, 8'h00);  // Write PRODH=0x5A, PRODL=0x00
        read_sfr(aPRODH, read_val);
        if (read_val !== test_val) begin
            $fatal(1, "FAIL: [REQ_MULTIPLY] write_prodh: PRODH mismatch. Expected: 0x%02h, Got: 0x%02h",
                   test_val, read_val);
        end

        // Write 0xA5 to PRODH
        test_val = 8'hA5;
        direct_write_prod(test_val, 8'h00);
        read_sfr(aPRODH, read_val);
        if (read_val !== test_val) begin
            $fatal(1, "FAIL: [REQ_MULTIPLY] write_prodh: PRODH mismatch. Expected: 0x%02h, Got: 0x%02h",
                   test_val, read_val);
        end

        // Write 0x00 to PRODH
        test_val = 8'h00;
        direct_write_prod(test_val, 8'h00);
        read_sfr(aPRODH, read_val);
        if (read_val !== test_val) begin
            $fatal(1, "FAIL: [REQ_MULTIPLY] write_prodh: PRODH mismatch. Expected: 0x%02h, Got: 0x%02h",
                   test_val, read_val);
        end

        // Write 0xFF to PRODH
        test_val = 8'hFF;
        direct_write_prod(test_val, 8'h00);
        read_sfr(aPRODH, read_val);
        if (read_val !== test_val) begin
            $fatal(1, "FAIL: [REQ_MULTIPLY] write_prodh: PRODH mismatch. Expected: 0x%02h, Got: 0x%02h",
                   test_val, read_val);
        end

        $display("PASS: write_prodh");
    endtask

    // =====================================================================
    // Test: write_prodl
    // =====================================================================
    task automatic test_write_prodl();
        logic [7:0] test_val;
        logic [7:0] read_val;

        $display("TEST: write_prodl");

        // Write 0x5A to PRODL
        test_val = 8'h5A;
        direct_write_prod(8'h00, test_val);  // Write PRODH=0x00, PRODL=0x5A
        read_sfr(aPRODL, read_val);
        if (read_val !== test_val) begin
            $fatal(1, "FAIL: [REQ_MULTIPLY] write_prodl: PRODL mismatch. Expected: 0x%02h, Got: 0x%02h",
                   test_val, read_val);
        end

        // Write 0xA5 to PRODL
        test_val = 8'hA5;
        direct_write_prod(8'h00, test_val);
        read_sfr(aPRODL, read_val);
        if (read_val !== test_val) begin
            $fatal(1, "FAIL: [REQ_MULTIPLY] write_prodl: PRODL mismatch. Expected: 0x%02h, Got: 0x%02h",
                   test_val, read_val);
        end

        // Write 0x00 to PRODL
        test_val = 8'h00;
        direct_write_prod(8'h00, test_val);
        read_sfr(aPRODL, read_val);
        if (read_val !== test_val) begin
            $fatal(1, "FAIL: [REQ_MULTIPLY] write_prodl: PRODL mismatch. Expected: 0x%02h, Got: 0x%02h",
                   test_val, read_val);
        end

        // Write 0xFF to PRODL
        test_val = 8'hFF;
        direct_write_prod(8'h00, test_val);
        read_sfr(aPRODL, read_val);
        if (read_val !== test_val) begin
            $fatal(1, "FAIL: [REQ_MULTIPLY] write_prodl: PRODL mismatch. Expected: 0x%02h, Got: 0x%02h",
                   test_val, read_val);
        end

        $display("PASS: write_prodl");
    endtask

    // =====================================================================
    // Test: multiply_operation (MULLW variant) - comprehensive
    // =====================================================================
    task automatic test_multiply_operation_mullw();
        logic [7:0] wreg_val;
        logic [7:0] literal;
        logic [15:0] expected_product;

        $display("TEST: multiply_operation (MULLW)");

        // Test a range of values
        // 1 * 1 = 1
        wreg_val = 8'h01;
        literal = 8'h01;
        expected_product = 16'h0001;
        execute_mullw(wreg_val, literal);
        check_prod(expected_product[15:8], expected_product[7:0]);

        // 2 * 2 = 4
        wreg_val = 8'h02;
        literal = 8'h02;
        expected_product = 16'h0004;
        execute_mullw(wreg_val, literal);
        check_prod(expected_product[15:8], expected_product[7:0]);

        // 0x40 * 0x04 = 0x0100
        wreg_val = 8'h40;
        literal = 8'h04;
        expected_product = 16'h0100;
        execute_mullw(wreg_val, literal);
        check_prod(expected_product[15:8], expected_product[7:0]);

        // 0x55 * 0xAA = 0x3872
        wreg_val = 8'h55;
        literal = 8'hAA;
        expected_product = 16'h3872;
        execute_mullw(wreg_val, literal);
        check_prod(expected_product[15:8], expected_product[7:0]);

        // 0xAA * 0x55 = 0x3872 (commutative)
        wreg_val = 8'hAA;
        literal = 8'h55;
        expected_product = 16'h3872;
        execute_mullw(wreg_val, literal);
        check_prod(expected_product[15:8], expected_product[7:0]);

        $display("PASS: multiply_operation (MULLW)");
    endtask

    // =====================================================================
    // Main test sequence
    // =====================================================================
    initial begin
        $display("========================================");
        $display("Starting REQ_MULTIPLY tests");
        $display("========================================");

        init_core();

        // Run all tests
        test_write_prodh();
        test_write_prodl();
        test_multiply_zero_operand();
        test_multiply_nonzero_operands();
        test_multiply_maximum_operands();
        test_multiply_operation();
        test_multiply_operation_mullw();

        $display("========================================");
        $display("PASS: [REQ_MULTIPLY]");
        $display("========================================");
        $finish;
    end

endmodule
