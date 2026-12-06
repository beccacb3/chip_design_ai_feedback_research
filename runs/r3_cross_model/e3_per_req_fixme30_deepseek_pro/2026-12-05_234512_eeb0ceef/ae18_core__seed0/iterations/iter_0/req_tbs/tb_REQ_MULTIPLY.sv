// Testbench for REQ_MULTIPLY: 8x8 unsigned multiplication
// Tests multiply_operation, write_prodh, write_prodl, multiply_zero_operand,
// multiply_nonzero_operands, multiply_maximum_operands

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
    localparam [15:0] aPRODL = 16'hFFF3;
    localparam [15:0] aPRODH = 16'hFFF4;
    localparam [15:0] aWREG  = 16'hFFE8;
    localparam [15:0] aSTATUS = 16'hFFD8;
    localparam [15:0] aBSR   = 16'hFFE0;
    localparam [15:0] aFSR0L = 16'hFFE9;
    localparam [15:0] aFSR0H = 16'hFFEA;
    localparam [15:0] aINDF0 = 16'hFFEF;
    localparam [15:0] aPCL   = 16'hFFF9;
    localparam [15:0] aPCLATH = 16'hFFFA;
    localparam [15:0] aPCLATU = 16'hFFFB;
    localparam [15:0] aSTKPTR = 16'hFFFC;
    localparam [15:0] aTOSL  = 16'hFFFD;
    localparam [15:0] aTOSH  = 16'hFFFE;
    localparam [15:0] aTOSU  = 16'hFFFF;

    // Instruction opcodes (from DUT parameters)
    // MOVLW: 0x0E kk  -> loads literal into WREG
    // MOVWF: 0x6E ff  -> stores WREG to file register
    // MULLW: 0x0D kk  -> multiply literal by WREG, result in PRODH:PRODL
    // MOVF:  0x50 ff  -> move file register to WREG (d=0)
    // CLRF:  0x6A ff  -> clear file register
    // GOTO:  0xEF kk kk -> goto address
    // NOP:   0x00 00 00 00 -> no operation (used as filler)

    // Instruction memory model
    localparam IMEM_SIZE = 256;
    logic [15:0] imem [0:IMEM_SIZE-1];

    // Data memory model (SFR space and GPR space)
    localparam DMEM_SIZE = 4096; // 12-bit address space
    logic [7:0] dmem [0:DMEM_SIZE-1];

    // Expected PRODH and PRODL values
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
                iwb_dat_i <= imem[iwb_adr_o[ISIZ-1:1]]; // word-aligned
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

    // Task: initialize instruction memory to NOPs
    task automatic init_imem();
        for (int i = 0; i < IMEM_SIZE; i++) begin
            imem[i] = 16'h0000; // NOP (actually 0x0000 is not a valid NOP, but will be treated as such)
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

    // Task: write a value to a data memory location (SFR) via DUT's data bus
    // This simulates the DUT writing to SFRs during program execution
    // We pre-load dmem with expected values and let DUT read/write
    task automatic set_dmem(input logic [15:0] addr, input logic [7:0] data);
        dmem[addr] = data;
    endtask

    // Task: read a value from data memory (SFR)
    function automatic logic [7:0] get_dmem(input logic [15:0] addr);
        return dmem[addr];
    endfunction

    // Task: execute a MULLW instruction via program
    // MULLW kk: multiply WREG by literal kk, result in PRODH:PRODL
    // We need to set up WREG first, then execute MULLW
    task automatic exec_mullw(input logic [7:0] wreg_val, input logic [7:0] literal);
        logic [15:0] product;
        // Clear instruction memory
        init_imem();
        // Program:
        // 0: MOVLW wreg_val   (0x0E wreg_val)
        // 1: MULLW literal    (0x0D literal)
        // 2: GOTO 2           (infinite loop to stop)
        load_program(0, {8'h0E, wreg_val});       // MOVLW wreg_val
        load_program(1, {8'h0D, literal});        // MULLW literal
        load_program(2, {8'hEF, 8'h00, 8'h02});   // GOTO 2 (loop)

        // Reset and run
        do_reset();
        // Wait enough cycles for the instructions to execute
        wait_cycles(50);

        // Calculate expected product
        product = wreg_val * literal;
        expected_prodh = product[15:8];
        expected_prodl = product[7:0];
    endtask

    // Task: execute a direct write to PRODH via MOVWF
    task automatic write_prodh_direct(input logic [7:0] data);
        init_imem();
        // Program:
        // 0: MOVLW data        (0x0E data)
        // 1: MOVWF aPRODH      (0x6E aPRODH_low)  -- but MOVWF uses 8-bit address
        // 2: GOTO 2
        load_program(0, {8'h0E, data});
        load_program(1, {8'h6E, aPRODH[7:0]});
        load_program(2, {8'hEF, 8'h00, 8'h02});

        do_reset();
        wait_cycles(50);
        expected_prodh = data;
        // PRODL should remain unchanged from previous state
    endtask

    // Task: execute a direct write to PRODL via MOVWF
    task automatic write_prodl_direct(input logic [7:0] data);
        init_imem();
        // Program:
        // 0: MOVLW data        (0x0E data)
        // 1: MOVWF aPRODL      (0x6E aPRODL_low)
        // 2: GOTO 2
        load_program(0, {8'h0E, data});
        load_program(1, {8'h6E, aPRODL[7:0]});
        load_program(2, {8'hEF, 8'h00, 8'h02});

        do_reset();
        wait_cycles(50);
        expected_prodl = data;
    endtask

    // Task: check PRODH and PRODL values against expected
    task automatic check_prod_regs();
        logic [7:0] actual_prodh;
        logic [7:0] actual_prodl;
        actual_prodh = get_dmem(aPRODH);
        actual_prodl = get_dmem(aPRODL);

        if (actual_prodh !== expected_prodh) begin
            $fatal(1, "FAIL: [REQ_MULTIPLY] PRODH mismatch: expected 0x%02h, got 0x%02h",
                   expected_prodh, actual_prodh);
        end
        if (actual_prodl !== expected_prodl) begin
            $fatal(1, "FAIL: [REQ_MULTIPLY] PRODL mismatch: expected 0x%02h, got 0x%02h",
                   expected_prodl, actual_prodl);
        end
    endtask

    // Task: check only PRODH
    task automatic check_prodh(input logic [7:0] exp);
        logic [7:0] actual;
        actual = get_dmem(aPRODH);
        if (actual !== exp) begin
            $fatal(1, "FAIL: [REQ_MULTIPLY] PRODH mismatch: expected 0x%02h, got 0x%02h",
                   exp, actual);
        end
    endtask

    // Task: check only PRODL
    task automatic check_prodl(input logic [7:0] exp);
        logic [7:0] actual;
        actual = get_dmem(aPRODL);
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
        // Various non-zero combinations
        exec_mullw(8'h03, 8'h05); // 3 * 5 = 15
        check_prod_regs();

        exec_mullw(8'h10, 8'h10); // 16 * 16 = 256
        check_prod_regs();

        exec_mullw(8'hFF, 8'h01); // 255 * 1 = 255
        check_prod_regs();

        exec_mullw(8'h01, 8'hFF); // 1 * 255 = 255
        check_prod_regs();

        exec_mullw(8'h0F, 8'h0F); // 15 * 15 = 225
        check_prod_regs();

        exec_mullw(8'h80, 8'h02); // 128 * 2 = 256
        check_prod_regs();

        exec_mullw(8'h7F, 8'h02); // 127 * 2 = 254
        check_prod_regs();
    endtask

    // Test: multiply_maximum_operands
    task automatic test_multiply_maximum_operands();
        $display("TEST: multiply_maximum_operands");
        // 255 * 255 = 65025 = 0xFE01
        exec_mullw(8'hFF, 8'hFF);
        check_prod_regs();
    endtask

    // Test: multiply_operation (general multiply functionality)
    task automatic test_multiply_operation();
        $display("TEST: multiply_operation");
        // This covers the basic multiply operation with various values
        // Already covered by above, but we add edge cases

        // Test that multiplication does not affect other SFRs
        exec_mullw(8'h12, 8'h34);
        check_prod_regs();
        // Check that STATUS register is not corrupted (we don't know exact value, but it should be valid)
        // We just verify PRODH/PRODL are correct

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

        // Now directly write to PRODH
        write_prodh_direct(8'h5A);
        check_prodh(8'h5A);
        // PRODL should retain its previous value
        check_prodl(expected_prodl);

        // Write another value
        write_prodh_direct(8'hA5);
        check_prodh(8'hA5);
        check_prodl(expected_prodl);

        // Write 0x00
        write_prodh_direct(8'h00);
        check_prodh(8'h00);
        check_prodl(expected_prodl);

        // Write 0xFF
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

        // Now directly write to PRODL
        write_prodl_direct(8'h3C);
        check_prodl(8'h3C);
        // PRODH should retain its previous value
        check_prodh(expected_prodh);

        // Write another value
        write_prodl_direct(8'hC3);
        check_prodl(8'hC3);
        check_prodh(expected_prodh);

        // Write 0x00
        write_prodl_direct(8'h00);
        check_prodl(8'h00);
        check_prodh(expected_prodh);

        // Write 0xFF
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
