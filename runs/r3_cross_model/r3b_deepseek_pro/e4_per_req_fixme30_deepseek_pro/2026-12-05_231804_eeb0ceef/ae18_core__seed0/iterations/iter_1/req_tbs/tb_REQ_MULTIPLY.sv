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
    localparam [15:0] aBSR    = 16'hFFE0;

    // Memory models
    logic [15:0] i_mem [0:((1<<ISIZ)-1)];
    logic [7:0]  d_mem [0:((1<<DSIZ)-1)];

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

    // Instruction memory response (combinational)
    always_comb begin
        iwb_dat_i = i_mem[iwb_adr_o];
    end

    // Data memory response (combinational)
    always_comb begin
        dwb_dat_i = d_mem[dwb_adr_o];
    end

    // Wishbone acknowledgment (registered, one cycle delay)
    always_ff @(posedge clk_i or posedge rst_i) begin
        if (rst_i) begin
            iwb_ack_i <= 1'b0;
            dwb_ack_i <= 1'b0;
        end else begin
            iwb_ack_i <= iwb_stb_o;
            dwb_ack_i <= dwb_stb_o;
        end
    end

    // Data memory write handling
    always_ff @(posedge clk_i) begin
        if (dwb_stb_o && dwb_we_o && dwb_ack_i) begin
            d_mem[dwb_adr_o] <= dwb_dat_o;
        end
    end

    // =====================================================================
    // Helper tasks
    // =====================================================================

    // Task: Assert reset and initialize all state
    task automatic init_core();
        integer i;
        clk_i   = 0;
        rst_i   = 1;
        // Assert reset
        int_i   = 2'b00;
        inte_i  = 2'b00;

        // Clear instruction memory
        for (i = 0; i < (1<<ISIZ); i++) begin
            i_mem[i] = 16'h0000;
        end
        // Clear data memory
        for (i = 0; i < (1<<DSIZ); i++) begin
            d_mem[i] = 8'h00;
        end

        // Hold reset for several cycles
        repeat(10) @(posedge clk_i);
        rst_i = 0;
        // Wait for core to stabilize after reset
        repeat(5) @(posedge clk_i);
    endtask

    // Task: Load a program into instruction memory and execute it.
    // The program is an array of 16-bit words. The core is reset,
    // the program is loaded starting at address 0, then the core
    // runs for a specified number of cycles.
    task automatic run_program(input logic [15:0] program [], input int num_cycles);
        integer i;
        // Assert reset to restart core from address 0
        rst_i = 1;
        repeat(3) @(posedge clk_i);
        // Load program into instruction memory
        for (i = 0; i < program.size(); i++) begin
            i_mem[i] = program[i];
        end
        // Fill remaining memory with NOPs (0x0000 = NOP in many ISAs,
        // but we'll use GOTO $ to be safe if program counter runs away)
        for (i = program.size(); i < (1<<ISIZ); i++) begin
            i_mem[i] = 16'h0000;
        end
        // Release reset
        rst_i = 0;
        // Run for specified cycles
        repeat(num_cycles) @(posedge clk_i);
    endtask

    // Task: Directly write a value to a data memory SFR address
    // by constructing and executing a small program.
    // This program:
    //   1. Sets BSR to 0x0F (bank 15) for SFR access
    //   2. Loads WREG with the desired data
    //   3. Writes WREG to the target SFR address
    //   4. Loops forever
    task automatic write_sfr_via_program(input [15:0] addr, input [7:0] data);
        logic [15:0] prog [0:4];
        // MOVLW 0x0F  -> opcode 0x0E, literal 0x0F
        prog[0] = {8'h0E, 8'h0F};
        // MOVWF BSR   -> opcode 0x6E, addr[6:0] of aBSR (0xFFE0 -> 0x60)
        prog[1] = {8'h6E, 8'h60};
        // MOVLW <data>
        prog[2] = {8'h0E, data};
        // MOVWF <addr[6:0]>
        prog[3] = {8'h6E, addr[6:0]};
        // GOTO 0x0004 (infinite loop on this instruction)
        // GOTO opcode: 0xEF, address low byte
        prog[4] = {8'hEF, 8'h04};

        run_program(prog, 80);
    endtask

    // Task: Execute MULLW instruction (multiply WREG by literal)
    // Program:
    //   1. Set BSR to 0x0F
    //   2. Load WREG with wreg_val
    //   3. Execute MULLW <literal>
    //   4. Loop forever
    task automatic execute_mullw(input [7:0] wreg_val, input [7:0] literal);
        logic [15:0] prog [0:4];
        // MOVLW 0x0F (BSR = 15)
        prog[0] = {8'h0E, 8'h0F};
        // MOVWF BSR (0x60)
        prog[1] = {8'h6E, 8'h60};
        // MOVLW <wreg_val>
        prog[2] = {8'h0E, wreg_val};
        // MOVWF WREG (aWREG = 0xFFE8, low 7 bits = 0x68)
        prog[3] = {8'h6E, 8'h68};
        // MULLW <literal> (opcode 0x0D)
        // We need to add this after the WREG write, but we only have 5 slots.
        // Let's restructure: combine BSR setup with WREG load differently.
        // Actually, we can set BSR once and then do multiple operations.
        // For simplicity, let's make a longer program array.
    endtask

    // Task: Execute a complete multiply test sequence.
    // This builds a single program that:
    //   1. Sets BSR to 0x0F
    //   2. Loads WREG with operand A
    //   3. Executes MULLW with operand B
    //   4. Loops forever
    // Then runs it and checks PRODH/PRODL via data memory model.
    task automatic test_mullw(input [7:0] op_a, input [7:0] op_b,
                              input [7:0] exp_prodh, input [7:0] exp_prodl);
        logic [15:0] prog [0:5];
        logic [7:0]  actual_prodh;
        logic [7:0]  actual_prodl;

        // Program:
        // 0: MOVLW 0x0F        ; WREG = 0x0F (BSR value for bank 15)
        // 1: MOVWF BSR         ; BSR = 0x0F (BSR addr low = 0x60)
        // 2: MOVLW <op_a>      ; WREG = op_a
        // 3: MOVWF WREG        ; WREG = op_a (WREG addr low = 0x68)
        // 4: MULLW <op_b>      ; PRODH:PRODL = WREG * op_b
        // 5: GOTO 5            ; infinite loop

        prog[0] = {8'h0E, 8'h0F};
        prog[1] = {8'h6E, 8'h60};
        prog[2] = {8'h0E, op_a};
        prog[3] = {8'h6E, 8'h68};
        prog[4] = {8'h0D, op_b};
        prog[5] = {8'hEF, 8'h05};

        run_program(prog, 120);

        // Read results from data memory model
        actual_prodh = d_mem[aPRODH];
        actual_prodl = d_mem[aPRODL];

        if (actual_prodh !== exp_prodh) begin
            $fatal(1, "FAIL: [REQ_MULTIPLY] PRODH mismatch. op_a=0x%02h op_b=0x%02h Expected: 0x%02h, Got: 0x%02h",
                   op_a, op_b, exp_prodh, actual_prodh);
        end
        if (actual_prodl !== exp_prodl) begin
            $fatal(1, "FAIL: [REQ_MULTIPLY] PRODL mismatch. op_a=0x%02h op_b=0x%02h Expected: 0x%02h, Got: 0x%02h",
                   op_a, op_b, exp_prodl, actual_prodl);
        end
    endtask

    // Task: Execute MULWF instruction (multiply WREG by file register)
    // Program:
    //   1. Set BSR to 0x0F
    //   2. Write file_val to target file register address
    //   3. Load WREG with wreg_val
    //   4. Execute MULWF <file_addr>
    //   5. Loop forever
    task automatic test_mulwf(input [7:0] wreg_val, input [7:0] file_val,
                              input [15:0] file_addr,
                              input [7:0] exp_prodh, input [7:0] exp_prodl);
        logic [15:0] prog [0:7];
        logic [7:0]  actual_prodh;
        logic [7:0]  actual_prodl;

        // Program:
        // 0: MOVLW 0x0F              ; WREG = 0x0F
        // 1: MOVWF BSR               ; BSR = 0x0F
        // 2: MOVLW <file_val>        ; WREG = file_val
        // 3: MOVWF <file_addr[6:0]>  ; file_reg = file_val
        // 4: MOVLW <wreg_val>        ; WREG = wreg_val
        // 5: MOVWF WREG              ; WREG = wreg_val
        // 6: MULWF <file_addr[6:0]>  ; PRODH:PRODL = WREG * file_reg
        // 7: GOTO 7                  ; infinite loop

        prog[0] = {8'h0E, 8'h0F};
        prog[1] = {8'h6E, 8'h60};
        prog[2] = {8'h0E, file_val};
        prog[3] = {8'h6E, file_addr[6:0]};
        prog[4] = {8'h0E, wreg_val};
        prog[5] = {8'h6E, 8'h68};
        prog[6] = {8'h03, {1'b0, file_addr[6:0]}};
        prog[7] = {8'hEF, 8'h07};

        run_program(prog, 160);

        actual_prodh = d_mem[aPRODH];
        actual_prodl = d_mem[aPRODL];

        if (actual_prodh !== exp_prodh) begin
            $fatal(1, "FAIL: [REQ_MULTIPLY] MULWF PRODH mismatch. wreg=0x%02h file=0x%02h Expected: 0x%02h, Got: 0x%02h",
                   wreg_val, file_val, exp_prodh, actual_prodh);
        end
        if (actual_prodl !== exp_prodl) begin
            $fatal(1, "FAIL: [REQ_MULTIPLY] MULWF PRODL mismatch. wreg=0x%02h file=0x%02h Expected: 0x%02h, Got: 0x%02h",
                   wreg_val, file_val, exp_prodl, actual_prodl);
        end
    endtask

    // Task: Direct write to PRODH and PRODL via SFR addresses
    // and verify by reading back from data memory model.
    task automatic direct_write_and_check_prod(input [7:0] prodh_val, input [7:0] prodl_val);
        logic [7:0] read_val;

        // Write PRODH
        write_sfr_via_program(aPRODH, prodh_val);
        read_val = d_mem[aPRODH];
        if (read_val !== prodh_val) begin
            $fatal(1, "FAIL: [REQ_MULTIPLY] write_prodh: PRODH mismatch. Wrote: 0x%02h, Read: 0x%02h",
                   prodh_val, read_val);
        end

        // Write PRODL
        write_sfr_via_program(aPRODL, prodl_val);
        read_val = d_mem[aPRODL];
        if (read_val !== prodl_val) begin
            $fatal(1, "FAIL: [REQ_MULTIPLY] write_prodl: PRODL mismatch. Wrote: 0x%02h, Read: 0x%02h",
                   prodl_val, read_val);
        end
    endtask

    // =====================================================================
    // Test: multiply_zero_operand
    // =====================================================================
    task automatic test_multiply_zero_operand();
        $display("TEST: multiply_zero_operand");

        // 0 * 0 = 0
        test_mullw(8'h00, 8'h00, 8'h00, 8'h00);
        // 0 * 0x55 = 0
        test_mullw(8'h00, 8'h55, 8'h00, 8'h00);
        // 0xAA * 0 = 0
        test_mullw(8'hAA, 8'h00, 8'h00, 8'h00);

        $display("PASS: multiply_zero_operand");
    endtask

    // =====================================================================
    // Test: multiply_nonzero_operands
    // =====================================================================
    task automatic test_multiply_nonzero_operands();
        $display("TEST: multiply_nonzero_operands");

        // 3 * 5 = 15
        test_mullw(8'h03, 8'h05, 8'h00, 8'h0F);
        // 0x10 * 0x10 = 0x0100
        test_mullw(8'h10, 8'h10, 8'h01, 8'h00);
        // 0x7F * 0x02 = 0x00FE
        test_mullw(8'h7F, 8'h02, 8'h00, 8'hFE);
        // 0x0F * 0x0F = 0x00E1
        test_mullw(8'h0F, 8'h0F, 8'h00, 8'hE1);
        // 0x12 * 0x34 = 0x03A8
        test_mullw(8'h12, 8'h34, 8'h03, 8'hA8);

        $display("PASS: multiply_nonzero_operands");
    endtask

    // =====================================================================
    // Test: multiply_maximum_operands
    // =====================================================================
    task automatic test_multiply_maximum_operands();
        $display("TEST: multiply_maximum_operands");

        // 0xFF * 0xFF = 0xFE01
        test_mullw(8'hFF, 8'hFF, 8'hFE, 8'h01);
        // 0xFF * 0x01 = 0x00FF
        test_mullw(8'hFF, 8'h01, 8'h00, 8'hFF);
        // 0x01 * 0xFF = 0x00FF
        test_mullw(8'h01, 8'hFF, 8'h00, 8'hFF);
        // 0x80 * 0x02 = 0x0100
        test_mullw(8'h80, 8'h02, 8'h01, 8'h00);

        $display("PASS: multiply_maximum_operands");
    endtask

    // =====================================================================
    // Test: multiply_operation (MULWF variant)
    // =====================================================================
    task automatic test_multiply_operation_mulwf();
        $display("TEST: multiply_operation (MULWF)");

        // Use a GP register in access bank (0x0020)
        // 5 * 3 = 15
        test_mulwf(8'h05, 8'h03, 16'h0020, 8'h00, 8'h0F);
        // 0x10 * 0x10 = 0x0100
        test_mulwf(8'h10, 8'h10, 16'h0020, 8'h01, 8'h00);
        // 0xFF * 0xFF = 0xFE01
        test_mulwf(8'hFF, 8'hFF, 16'h0020, 8'hFE, 8'h01);

        $display("PASS: multiply_operation (MULWF)");
    endtask

    // =====================================================================
    // Test: multiply_operation (MULLW variant) - comprehensive
    // =====================================================================
    task automatic test_multiply_operation_mullw();
        $display("TEST: multiply_operation (MULLW)");

        // 1 * 1 = 1
        test_mullw(8'h01, 8'h01, 8'h00, 8'h01);
        // 2 * 2 = 4
        test_mullw(8'h02, 8'h02, 8'h00, 8'h04);
        // 0x40 * 0x04 = 0x0100
        test_mullw(8'h40, 8'h04, 8'h01, 8'h00);
        // 0x55 * 0xAA = 0x3872
        test_mullw(8'h55, 8'hAA, 8'h38, 8'h72);
        // 0xAA * 0x55 = 0x3872 (commutative)
        test_mullw(8'hAA, 8'h55, 8'h38, 8'h72);

        $display("PASS: multiply_operation (MULLW)");
    endtask

    // =====================================================================
    // Test: write_prodh
    // =====================================================================
    task automatic test_write_prodh();
        $display("TEST: write_prodh");

        direct_write_and_check_prod(8'h5A, 8'h00);
        direct_write_and_check_prod(8'hA5, 8'h00);
        direct_write_and_check_prod(8'h00, 8'h00);
        direct_write_and_check_prod(8'hFF, 8'h00);

        $display("PASS: write_prodh");
    endtask

    // =====================================================================
    // Test: write_prodl
    // =====================================================================
    task automatic test_write_prodl();
        $display("TEST: write_prodl");

        direct_write_and_check_prod(8'h00, 8'h5A);
        direct_write_and_check_prod(8'h00, 8'hA5);
        direct_write_and_check_prod(8'h00, 8'h00);
        direct_write_and_check_prod(8'h00, 8'hFF);

        $display("PASS: write_prodl");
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
        test_multiply_operation_mulwf();
        test_multiply_operation_mullw();

        $display("========================================");
        $display("PASS: [REQ_MULTIPLY]");
        $display("========================================");
        $finish;
    end

endmodule
