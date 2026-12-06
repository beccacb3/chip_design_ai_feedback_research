// Testbench for REQ_MULTIPLY: 8x8 unsigned multiplication
// Tests multiply_operation, write_prodh, write_prodl, multiply_zero_operand,
// multiply_nonzero_operands, multiply_maximum_operands
//
// Strategy: The DUT's internal SFR writes (PRODH, PRODL) may not appear on the
// external Wishbone data bus. To observe them, we execute a program that:
//   1. Performs the operation under test (MULLW or direct MOVWF to PRODH/PRODL).
//   2. Waits sufficient cycles for multi-cycle operations to complete.
//   3. Copies PRODH and PRODL to GPR locations (0x20, 0x21) via MOVF instructions.
//   4. The testbench reads those GPR locations from dmem after the program runs.
// This ensures we observe the actual DUT internal state through legal bus reads.

`timescale 1ns / 1ps

module tb_REQ_MULTIPLY;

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

    // SFR addresses from DUT parameters
    localparam [15:0] aPRODL  = 16'hFFF3;
    localparam [15:0] aPRODH  = 16'hFFF4;
    localparam [15:0] aWREG   = 16'hFFE8;
    localparam [15:0] aSTATUS = 16'hFFD8;
    localparam [15:0] aBSR    = 16'hFFE0;
    localparam [15:0] aFSR0L  = 16'hFFE9;
    localparam [15:0] aFSR0H  = 16'hFFEA;
    localparam [15:0] aINDF0  = 16'hFFEF;
    localparam [15:0] aPCL    = 16'hFFF9;
    localparam [15:0] aPCLATH = 16'hFFFA;
    localparam [15:0] aPCLATU = 16'hFFFB;
    localparam [15:0] aSTKPTR = 16'hFFFC;
    localparam [15:0] aTOSL   = 16'hFFFD;
    localparam [15:0] aTOSH   = 16'hFFFE;
    localparam [15:0] aTOSU   = 16'hFFFF;

    // GPR locations for observing PRODH/PRODL
    localparam [7:0] GPR_PRODH_COPY = 8'h20;
    localparam [7:0] GPR_PRODL_COPY = 8'h21;

    // Number of NOPs to insert after MULLW before reading product registers
    // This accounts for potential multi-cycle multiply execution
    localparam MUL_SETTLE_NOP_COUNT = 4;

    // Instruction memory model
    localparam IMEM_SIZE = 256;
    logic [15:0] imem [0:IMEM_SIZE-1];

    // Data memory model (SFR space and GPR space)
    localparam DMEM_SIZE = 4096;
    logic [7:0] dmem [0:DMEM_SIZE-1];

    // Expected values
    logic [7:0] expected_prodh;
    logic [7:0] expected_prodl;

    // Clock generation
    always #5 clk_i = ~clk_i;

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

    // Wishbone instruction bus responder
    always_ff @(posedge clk_i or posedge rst_i) begin
        if (rst_i) begin
            iwb_ack_i <= 1'b0;
            iwb_dat_i <= 16'h0000;
        end else begin
            if (iwb_stb_o && !iwb_ack_i) begin
                iwb_ack_i <= 1'b1;
                iwb_dat_i <= imem[iwb_adr_o[ISIZ-1:1]];
            end else begin
                iwb_ack_i <= 1'b0;
            end
        end
    end

    // Wishbone data bus responder
    always_ff @(posedge clk_i or posedge rst_i) begin
        if (rst_i) begin
            dwb_ack_i <= 1'b0;
            dwb_dat_i <= 8'h00;
        end else begin
            if (dwb_stb_o && !dwb_ack_i) begin
                dwb_ack_i <= 1'b1;
                if (dwb_we_o) begin
                    dmem[dwb_adr_o] <= dwb_dat_o;
                    dwb_dat_i <= 8'h00;
                end else begin
                    dwb_dat_i <= dmem[dwb_adr_o];
                end
            end else begin
                dwb_ack_i <= 1'b0;
            end
        end
    end

    // Interrupt inputs (tied off)
    assign int_i = 2'b00;
    assign inte_i = 2'b00;

    // Task: load instruction memory with a program
    task automatic load_program(input int addr, input logic [15:0] instr);
        imem[addr] = instr;
    endtask

    // Task: initialize instruction memory to NOPs (0x0000)
    task automatic init_imem();
        for (int i = 0; i < IMEM_SIZE; i++) begin
            imem[i] = 16'h0000;
        end
    endtask

    // Task: initialize data memory to zeros
    task automatic init_dmem();
        for (int i = 0; i < DMEM_SIZE; i++) begin
            dmem[i] = 8'h00;
        end
    endtask

    // Task: reset the DUT
    task automatic do_reset();
        rst_i <= 1'b1;
        repeat(5) @(posedge clk_i);
        rst_i <= 1'b0;
        repeat(5) @(posedge clk_i);
    endtask

    // Task: wait for a specific number of clock cycles
    task automatic wait_cycles(input int n);
        repeat(n) @(posedge clk_i);
    endtask

    // Task: read a value from data memory (GPR)
    function automatic logic [7:0] get_dmem(input logic [15:0] addr);
        return dmem[addr];
    endfunction

    // Task: build and run a program that executes MULLW, then copies
    // PRODH and PRODL to GPR locations for observation.
    // The program structure:
    //   0: MOVLW wreg_val
    //   1: MULLW literal
    //   2..(2+N-1): NOP (settle cycles for multiply result)
    //   2+N: MOVF  aPRODH, W  (read PRODH into WREG)
    //   3+N: MOVWF GPR_PRODH_COPY
    //   4+N: MOVF  aPRODL, W  (read PRODL into WREG)
    //   5+N: MOVWF GPR_PRODL_COPY
    //   6+N: GOTO  6+N        (infinite loop)
    task automatic exec_mullw(input logic [7:0] wreg_val, input logic [7:0] literal);
        int pc;
        logic [15:0] product;
        init_imem();
        pc = 0;
        load_program(pc, {8'h0E, wreg_val});                    // MOVLW wreg_val
        pc = pc + 1;
        load_program(pc, {8'h0D, literal});                     // MULLW literal
        pc = pc + 1;

        // Insert NOPs to allow multiply result to settle
        for (int i = 0; i < MUL_SETTLE_NOP_COUNT; i++) begin
            load_program(pc, 16'h0000);                         // NOP
            pc = pc + 1;
        end

        load_program(pc, {8'h50, aPRODH[7:0]});                 // MOVF PRODH, W
        pc = pc + 1;
        load_program(pc, {8'h6E, GPR_PRODH_COPY});              // MOVWF GPR_PRODH_COPY
        pc = pc + 1;
        load_program(pc, {8'h50, aPRODL[7:0]});                 // MOVF PRODL, W
        pc = pc + 1;
        load_program(pc, {8'h6E, GPR_PRODL_COPY});              // MOVWF GPR_PRODL_COPY
        pc = pc + 1;
        load_program(pc, {8'hEF, 8'h00, pc[7:0]});              // GOTO pc (infinite loop)

        do_reset();
        // Wait enough cycles for the program to execute fully
        // Each instruction takes multiple cycles; provide ample time
        wait_cycles(200);

        product = wreg_val * literal;
        expected_prodh = product[15:8];
        expected_prodl = product[7:0];
    endtask

    // Task: build and run a program that writes PRODH directly via MOVWF,
    // then copies PRODH and PRODL to GPR locations.
    // The program structure:
    //   0: MOVLW data
    //   1: MOVWF PRODH
    //   2..(2+N-1): NOP (settle cycles)
    //   2+N: MOVF  aPRODH, W
    //   3+N: MOVWF GPR_PRODH_COPY
    //   4+N: MOVF  aPRODL, W
    //   5+N: MOVWF GPR_PRODL_COPY
    //   6+N: GOTO  6+N
    task automatic write_prodh_direct(input logic [7:0] data);
        int pc;
        init_imem();
        pc = 0;
        load_program(pc, {8'h0E, data});                        // MOVLW data
        pc = pc + 1;
        load_program(pc, {8'h6E, aPRODH[7:0]});                 // MOVWF PRODH
        pc = pc + 1;

        // Insert NOPs to allow write to settle
        for (int i = 0; i < MUL_SETTLE_NOP_COUNT; i++) begin
            load_program(pc, 16'h0000);                         // NOP
            pc = pc + 1;
        end

        load_program(pc, {8'h50, aPRODH[7:0]});                 // MOVF PRODH, W
        pc = pc + 1;
        load_program(pc, {8'h6E, GPR_PRODH_COPY});              // MOVWF GPR_PRODH_COPY
        pc = pc + 1;
        load_program(pc, {8'h50, aPRODL[7:0]});                 // MOVF PRODL, W
        pc = pc + 1;
        load_program(pc, {8'h6E, GPR_PRODL_COPY});              // MOVWF GPR_PRODL_COPY
        pc = pc + 1;
        load_program(pc, {8'hEF, 8'h00, pc[7:0]});              // GOTO pc

        do_reset();
        wait_cycles(200);
        expected_prodh = data;
        // expected_prodl is set by caller before calling this task
    endtask

    // Task: build and run a program that writes PRODL directly via MOVWF,
    // then copies PRODH and PRODL to GPR locations.
    // The program structure:
    //   0: MOVLW data
    //   1: MOVWF PRODL
    //   2..(2+N-1): NOP (settle cycles)
    //   2+N: MOVF  aPRODH, W
    //   3+N: MOVWF GPR_PRODH_COPY
    //   4+N: MOVF  aPRODL, W
    //   5+N: MOVWF GPR_PRODL_COPY
    //   6+N: GOTO  6+N
    task automatic write_prodl_direct(input logic [7:0] data);
        int pc;
        init_imem();
        pc = 0;
        load_program(pc, {8'h0E, data});                        // MOVLW data
        pc = pc + 1;
        load_program(pc, {8'h6E, aPRODL[7:0]});                 // MOVWF PRODL
        pc = pc + 1;

        // Insert NOPs to allow write to settle
        for (int i = 0; i < MUL_SETTLE_NOP_COUNT; i++) begin
            load_program(pc, 16'h0000);                         // NOP
            pc = pc + 1;
        end

        load_program(pc, {8'h50, aPRODH[7:0]});                 // MOVF PRODH, W
        pc = pc + 1;
        load_program(pc, {8'h6E, GPR_PRODH_COPY});              // MOVWF GPR_PRODH_COPY
        pc = pc + 1;
        load_program(pc, {8'h50, aPRODL[7:0]});                 // MOVF PRODL, W
        pc = pc + 1;
        load_program(pc, {8'h6E, GPR_PRODL_COPY});              // MOVWF GPR_PRODL_COPY
        pc = pc + 1;
        load_program(pc, {8'hEF, 8'h00, pc[7:0]});              // GOTO pc

        do_reset();
        wait_cycles(200);
        expected_prodl = data;
        // expected_prodh is set by caller before calling this task
    endtask

    // Task: check PRODH and PRODL values via GPR copies
    task automatic check_prod_regs();
        logic [7:0] actual_prodh;
        logic [7:0] actual_prodl;
        actual_prodh = get_dmem({8'h00, GPR_PRODH_COPY});
        actual_prodl = get_dmem({8'h00, GPR_PRODL_COPY});

        if (actual_prodh !== expected_prodh) begin
            $fatal(1, "FAIL: [REQ_MULTIPLY] PRODH mismatch: expected 0x%02h, got 0x%02h",
                   expected_prodh, actual_prodh);
        end
        if (actual_prodl !== expected_prodl) begin
            $fatal(1, "FAIL: [REQ_MULTIPLY] PRODL mismatch: expected 0x%02h, got 0x%02h",
                   expected_prodl, actual_prodl);
        end
    endtask

    // Task: check only PRODH via GPR copy
    task automatic check_prodh(input logic [7:0] exp);
        logic [7:0] actual;
        actual = get_dmem({8'h00, GPR_PRODH_COPY});
        if (actual !== exp) begin
            $fatal(1, "FAIL: [REQ_MULTIPLY] PRODH mismatch: expected 0x%02h, got 0x%02h",
                   exp, actual);
        end
    endtask

    // Task: check only PRODL via GPR copy
    task automatic check_prodl(input logic [7:0] exp);
        logic [7:0] actual;
        actual = get_dmem({8'h00, GPR_PRODL_COPY});
        if (actual !== exp) begin
            $fatal(1, "FAIL: [REQ_MULTIPLY] PRODL mismatch: expected 0x%02h, got 0x%02h",
                   exp, actual);
        end
    endtask

    // =============================================
    // Test procedures
    // =============================================

    // Test: multiply_zero_operand
    task automatic test_multiply_zero_operand();
        $display("TEST: multiply_zero_operand");
        // Case 1: WREG = 0, literal = 0
        exec_mullw(8'h00, 8'h00);
        check_prod_regs();

        // Case 2: WREG = 0, literal = 0x55
        exec_mullw(8'h00, 8'h55);
        check_prod_regs();

        // Case 3: WREG = 0xAA, literal = 0
        exec_mullw(8'hAA, 8'h00);
        check_prod_regs();
    endtask

    // Test: multiply_nonzero_operands
    task automatic test_multiply_nonzero_operands();
        $display("TEST: multiply_nonzero_operands");
        exec_mullw(8'h03, 8'h05);
        check_prod_regs();

        exec_mullw(8'h10, 8'h10);
        check_prod_regs();

        exec_mullw(8'hFF, 8'h01);
        check_prod_regs();

        exec_mullw(8'h01, 8'hFF);
        check_prod_regs();

        exec_mullw(8'h0F, 8'h0F);
        check_prod_regs();

        exec_mullw(8'h80, 8'h02);
        check_prod_regs();

        exec_mullw(8'h7F, 8'h02);
        check_prod_regs();
    endtask

    // Test: multiply_maximum_operands
    task automatic test_multiply_maximum_operands();
        $display("TEST: multiply_maximum_operands");
        exec_mullw(8'hFF, 8'hFF);
        check_prod_regs();
    endtask

    // Test: multiply_operation (general multiply functionality)
    task automatic test_multiply_operation();
        $display("TEST: multiply_operation");
        exec_mullw(8'h12, 8'h34);
        check_prod_regs();

        // Test consecutive multiplications
        exec_mullw(8'h11, 8'h22);
        check_prod_regs();
        exec_mullw(8'h33, 8'h44);
        check_prod_regs();
    endtask

    // Test: write_prodh
    task automatic test_write_prodh();
        $display("TEST: write_prodh");
        // First set a known state via multiplication
        exec_mullw(8'hAA, 8'hBB);
        check_prod_regs();

        // Now directly write to PRODH; PRODL should retain its value
        write_prodh_direct(8'h5A);
        check_prodh(8'h5A);
        check_prodl(expected_prodl);

        write_prodh_direct(8'hA5);
        check_prodh(8'hA5);
        check_prodl(expected_prodl);

        write_prodh_direct(8'h00);
        check_prodh(8'h00);
        check_prodl(expected_prodl);

        write_prodh_direct(8'hFF);
        check_prodh(8'hFF);
        check_prodl(expected_prodl);
    endtask

    // Test: write_prodl
    task automatic test_write_prodl();
        $display("TEST: write_prodl");
        // First set a known state via multiplication
        exec_mullw(8'hCC, 8'hDD);
        check_prod_regs();

        // Now directly write to PRODL; PRODH should retain its value
        write_prodl_direct(8'h3C);
        check_prodl(8'h3C);
        check_prodh(expected_prodh);

        write_prodl_direct(8'hC3);
        check_prodl(8'hC3);
        check_prodh(expected_prodh);

        write_prodl_direct(8'h00);
        check_prodl(8'h00);
        check_prodh(expected_prodh);

        write_prodl_direct(8'hFF);
        check_prodl(8'hFF);
        check_prodh(expected_prodh);
    endtask

    // Test: write both PRODH and PRODL directly
    task automatic test_write_both_direct();
        $display("TEST: write_both_prod_direct");
        // Write PRODH first, then PRODL
        write_prodh_direct(8'h12);
        check_prodh(8'h12);
        write_prodl_direct(8'h34);
        check_prodl(8'h34);
        check_prodh(8'h12);

        // Write PRODL first, then PRODH
        write_prodl_direct(8'h56);
        check_prodl(8'h56);
        write_prodh_direct(8'h78);
        check_prodh(8'h78);
        check_prodl(8'h56);
    endtask

    // =============================================
    // Main test sequence
    // =============================================
    initial begin
        clk_i = 1'b0;
        rst_i = 1'b1;
        iwb_ack_i = 1'b0;
        iwb_dat_i = 16'h0000;
        dwb_ack_i = 1'b0;
        dwb_dat_i = 8'h00;

        // Initialize memories
        init_imem();
        init_dmem();

        // Release reset
        repeat(10) @(posedge clk_i);
        rst_i = 1'b0;
        repeat(10) @(posedge clk_i);

        $display("========================================");
        $display("Starting REQ_MULTIPLY tests");
        $display("========================================");

        // Run all tests
        test_multiply_zero_operand();
        test_multiply_nonzero_operands();
        test_multiply_maximum_operands();
        test_multiply_operation();
        test_write_prodh();
        test_write_prodl();
        test_write_both_direct();

        $display("========================================");
        $display("PASS: [REQ_MULTIPLY]");
        $display("========================================");
        $finish;
    end

endmodule
