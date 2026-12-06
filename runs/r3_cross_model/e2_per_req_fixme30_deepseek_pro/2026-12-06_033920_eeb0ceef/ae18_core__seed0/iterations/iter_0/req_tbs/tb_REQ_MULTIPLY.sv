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
    logic clk_i;
    logic rst_i;
    logic [15:0] iwb_dat_i;
    logic iwb_ack_i;
    logic [7:0]  dwb_dat_i;
    logic dwb_ack_i;
    logic [1:0]  int_i;
    logic [7:6]  inte_i;

    logic wb_clk_o;
    logic wb_rst_o;
    logic [ISIZ-1:0] iwb_adr_o;
    logic [15:0]     iwb_dat_o;
    logic            iwb_stb_o;
    logic            iwb_we_o;
    logic [1:0]      iwb_sel_o;
    logic [DSIZ-1:0] dwb_adr_o;
    logic [7:0]      dwb_dat_o;
    logic            dwb_stb_o;
    logic            dwb_we_o;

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

    // Opcode definitions
    localparam [3:0] MXALU_MUL = 4'hF;
    localparam [1:0] MXSRC_WREG = 2'h0;
    localparam [1:0] MXSRC_FILE = 2'h1;
    localparam [1:0] MXSRC_LIT  = 2'h3;
    localparam [1:0] MXTGT_WREG = 2'h0;
    localparam [1:0] MXTGT_FILE = 2'h1;
    localparam [1:0] MXDST_WREG = 2'h2;
    localparam [1:0] MXDST_FILE = 2'h3;
    localparam [2:0] MXSTA_NONE = 3'h0;
    localparam [2:0] MXNPC_INC  = 3'h0;
    localparam [2:0] MXSKP_NON  = 3'h0;
    localparam [1:0] MXSTK_NONE = 2'h0;
    localparam [1:0] MXSHA_NONE = 2'h0;
    localparam [3:0] MXTBL_NOP  = 4'h0;
    localparam [1:0] MXBSR_NUL  = 2'h0;

    // FSM states
    localparam [3:0] FSM_RUN = 4'h0;

    // Clock generation
    localparam CLK_PERIOD = 10;
    always #(CLK_PERIOD/2) clk_i = ~clk_i;

    // Instruction memory model
    logic [15:0] imem [0:1023];
    logic [19:0] iwb_adr_prev;

    // Data memory model
    logic [7:0] dmem [0:4095];
    logic [11:0] dwb_adr_prev;

    // Expected values for checking
    logic [7:0] expected_prodl;
    logic [7:0] expected_prodh;

    // Test tracking
    integer test_num;
    integer i;

    // ========================================================================
    // Clock and reset initialization
    // ========================================================================
    initial begin
        clk_i = 0;
        rst_i = 1;
        int_i = 2'b00;
        inte_i = 2'b00;
        iwb_ack_i = 0;
        dwb_ack_i = 0;
        iwb_dat_i = 16'h0000;
        dwb_dat_i = 8'h00;
        iwb_adr_prev = 20'h00000;
        dwb_adr_prev = 12'h000;

        // Initialize memories
        for (i = 0; i < 1024; i++) imem[i] = 16'h0000;
        for (i = 0; i < 4096; i++) dmem[i] = 8'h00;

        // Reset sequence
        repeat(5) @(posedge clk_i);
        rst_i = 0;
        repeat(5) @(posedge clk_i);

        // Run all tests
        test_num = 0;

        test_write_prodl();
        test_write_prodh();
        test_multiply_zero_operand();
        test_multiply_nonzero_operands();
        test_multiply_maximum_operands();
        test_multiply_operation();

        $display("PASS: [REQ_MULTIPLY]");
        $finish;
    end

    // ========================================================================
    // Wishbone bus response tasks
    // ========================================================================
    task automatic respond_iwb();
        iwb_ack_i <= 1;
        iwb_dat_i <= imem[iwb_adr_o[19:1]];
        @(posedge clk_i);
        iwb_ack_i <= 0;
    endtask

    task automatic respond_dwb();
        if (dwb_we_o) begin
            dmem[dwb_adr_o] <= dwb_dat_o;
        end else begin
            dwb_dat_i <= dmem[dwb_adr_o];
        end
        dwb_ack_i <= 1;
        @(posedge clk_i);
        dwb_ack_i <= 0;
    endtask

    // ========================================================================
    // Instruction encoding helper
    // ========================================================================
    function automatic [15:0] encode_alu_op(
        input [3:0] alu_op,
        input [1:0] src,
        input [1:0] tgt,
        input [1:0] dst,
        input [2:0] sta,
        input [2:0] npc,
        input [2:0] skp,
        input [1:0] stk,
        input [1:0] sha,
        input [3:0] tbl,
        input [1:0] bsr
    );
        encode_alu_op = {alu_op, src, tgt, dst, sta, npc, skp, stk, sha, tbl, bsr};
    endfunction

    // ========================================================================
    // Helper: Load a literal value into WREG via MOVLW instruction
    // MOVLW: ALU=MOVLB(0xC), SRC=LIT, TGT=WREG, DST=WREG
    // ========================================================================
    task automatic load_wreg_literal(input [7:0] val);
        logic [15:0] instr;
        begin
            // MOVLW: opcode 0xC (MXALU_MOVLB), src=LIT, tgt=WREG, dst=WREG
            instr = encode_alu_op(4'hC, MXSRC_LIT, MXTGT_WREG, MXDST_WREG,
                                  MXSTA_NONE, MXNPC_INC, MXSKP_NON,
                                  MXSTK_NONE, MXSHA_NONE, MXTBL_NOP, MXBSR_NUL);
            imem[0] = instr;
            imem[1] = {8'h00, val};  // literal value
            // NOP after
            imem[2] = 16'h0000;
            imem[3] = 16'h0000;

            // Execute: fetch instr, fetch literal, execute
            repeat(4) begin
                @(posedge clk_i);
                if (iwb_stb_o && !iwb_ack_i) respond_iwb();
                if (dwb_stb_o && !dwb_ack_i) respond_dwb();
            end
        end
    endtask

    // ========================================================================
    // Helper: Store WREG to a file register (SFR) via MOVWF-like operation
    // We use ALU op that passes WREG through to file destination
    // MOVWF: ALU=IOR (pass through), SRC=WREG, TGT=FILE, DST=FILE
    // ========================================================================
    task automatic store_wreg_to_file(input [15:0] addr);
        logic [15:0] instr;
        begin
            // MOVWF: opcode 0x1 (MXALU_IOR), src=WREG, tgt=FILE, dst=FILE
            instr = encode_alu_op(4'h1, MXSRC_WREG, MXTGT_FILE, MXDST_FILE,
                                  MXSTA_NONE, MXNPC_INC, MXSKP_NON,
                                  MXSTK_NONE, MXSHA_NONE, MXTBL_NOP, MXBSR_NUL);
            imem[0] = instr;
            imem[1] = addr;  // file register address
            imem[2] = 16'h0000;
            imem[3] = 16'h0000;

            repeat(4) begin
                @(posedge clk_i);
                if (iwb_stb_o && !iwb_ack_i) respond_iwb();
                if (dwb_stb_o && !dwb_ack_i) respond_dwb();
            end
        end
    endtask

    // ========================================================================
    // Helper: Load a literal into a file register via WREG
    // ========================================================================
    task automatic load_file_literal(input [15:0] addr, input [7:0] val);
        begin
            load_wreg_literal(val);
            store_wreg_to_file(addr);
        end
    endtask

    // ========================================================================
    // Helper: Read a file register into WREG
    // MOVF: ALU=IOR, SRC=FILE, TGT=WREG, DST=WREG
    // ========================================================================
    task automatic read_file_to_wreg(input [15:0] addr);
        logic [15:0] instr;
        begin
            instr = encode_alu_op(4'h1, MXSRC_FILE, MXTGT_WREG, MXDST_WREG,
                                  MXSTA_NONE, MXNPC_INC, MXSKP_NON,
                                  MXSTK_NONE, MXSHA_NONE, MXTBL_NOP, MXBSR_NUL);
            imem[0] = instr;
            imem[1] = addr;
            imem[2] = 16'h0000;
            imem[3] = 16'h0000;

            repeat(4) begin
                @(posedge clk_i);
                if (iwb_stb_o && !iwb_ack_i) respond_iwb();
                if (dwb_stb_o && !dwb_ack_i) respond_dwb();
            end
        end
    endtask

    // ========================================================================
    // Helper: Execute MULWF instruction (multiply WREG with file register)
    // MULWF: ALU=MUL(0xF), SRC=FILE, TGT=WREG, DST=FILE (result to PRODH:PRODL)
    // ========================================================================
    task automatic execute_mulwf(input [15:0] file_addr);
        logic [15:0] instr;
        begin
            instr = encode_alu_op(MXALU_MUL, MXSRC_FILE, MXTGT_WREG, MXDST_FILE,
                                  MXSTA_NONE, MXNPC_INC, MXSKP_NON,
                                  MXSTK_NONE, MXSHA_NONE, MXTBL_NOP, MXBSR_NUL);
            imem[0] = instr;
            imem[1] = file_addr;
            imem[2] = 16'h0000;
            imem[3] = 16'h0000;

            repeat(4) begin
                @(posedge clk_i);
                if (iwb_stb_o && !iwb_ack_i) respond_iwb();
                if (dwb_stb_o && !dwb_ack_i) respond_dwb();
            end
        end
    endtask

    // ========================================================================
    // Helper: Read PRODL via data memory access (SFR read)
    // We need to read the SFR through the DUT's internal SFR space.
    // The DUT accesses SFRs via data Wishbone bus at addresses within
    // the SFR range (0xFFF3 for PRODL, 0xFFF4 for PRODH).
    // We can monitor dwb_adr_o and dwb_dat_i to capture reads.
    // But to actively read, we need to execute a MOVF PRODL,W instruction.
    // ========================================================================
    task automatic read_prodl_to_wreg();
        read_file_to_wreg(aPRODL);
    endtask

    task automatic read_prodh_to_wreg();
        read_file_to_wreg(aPRODH);
    endtask

    // ========================================================================
    // Helper: Wait for DUT to become idle (FSM_RUN, no bus activity)
    // ========================================================================
    task automatic wait_idle();
        integer idle_count;
        begin
            idle_count = 0;
            while (idle_count < 10) begin
                @(posedge clk_i);
                if (iwb_stb_o && !iwb_ack_i) respond_iwb();
                if (dwb_stb_o && !dwb_ack_i) respond_dwb();
                if (!iwb_stb_o && !dwb_stb_o)
                    idle_count++;
                else
                    idle_count = 0;
            end
        end
    endtask

    // ========================================================================
    // Helper: Check PRODL and PRODH values via SFR reads
    // ========================================================================
    task automatic check_prod_regs(
        input [7:0] exp_prodl,
        input [7:0] exp_prodh,
        input string context
    );
        logic [7:0] read_val;
        begin
            // Read PRODL
            read_prodl_to_wreg();
            // Now WREG should contain PRODL value. We need to verify it.
            // We can store WREG to a known location and check via dmem.
            // But simpler: we can check the dmem model directly since
            // SFR writes go through dwb bus and we capture them in dmem.
            // However, SFR reads also go through dwb bus.
            // Let's use the dmem model to track expected SFR values.
            // Actually, the DUT writes PRODL/PRODH via dwb bus during MULWF.
            // We capture those writes in dmem. So we can check dmem directly.

            // For verification, we check the dmem model which mirrors SFR writes.
            if (dmem[aPRODL[11:0]] !== exp_prodl) begin
                $fatal(1, "FAIL: [REQ_MULTIPLY] %s: PRODL mismatch. Expected 0x%02h, got 0x%02h",
                       context, exp_prodl, dmem[aPRODL[11:0]]);
            end
            if (dmem[aPRODH[11:0]] !== exp_prodh) begin
                $fatal(1, "FAIL: [REQ_MULTIPLY] %s: PRODH mismatch. Expected 0x%02h, got 0x%02h",
                       context, exp_prodh, dmem[aPRODH[11:0]]);
            end
        end
    endtask

    // ========================================================================
    // TEST: write_prodl
    // Verify that PRODL can be written directly through its SFR address.
    // ========================================================================
    task automatic test_write_prodl();
        begin
            test_num++;
            $display("Test %0d: write_prodl", test_num);

            // Reset and initialize
            rst_i = 1;
            repeat(5) @(posedge clk_i);
            rst_i = 0;
            repeat(5) @(posedge clk_i);

            // Write 0x5A to PRODL via SFR write
            load_file_literal(aPRODL, 8'h5A);
            wait_idle();

            // Verify PRODL contains 0x5A
            if (dmem[aPRODL[11:0]] !== 8'h5A) begin
                $fatal(1, "FAIL: [REQ_MULTIPLY] write_prodl: PRODL should be 0x5A, got 0x%02h",
                       dmem[aPRODL[11:0]]);
            end

            // Write another value: 0xA5
            load_file_literal(aPRODL, 8'hA5);
            wait_idle();

            if (dmem[aPRODL[11:0]] !== 8'hA5) begin
                $fatal(1, "FAIL: [REQ_MULTIPLY] write_prodl: PRODL should be 0xA5, got 0x%02h",
                       dmem[aPRODL[11:0]]);
            end

            // Write 0x00
            load_file_literal(aPRODL, 8'h00);
            wait_idle();

            if (dmem[aPRODL[11:0]] !== 8'h00) begin
                $fatal(1, "FAIL: [REQ_MULTIPLY] write_prodl: PRODL should be 0x00, got 0x%02h",
                       dmem[aPRODL[11:0]]);
            end

            // Write 0xFF
            load_file_literal(aPRODL, 8'hFF);
            wait_idle();

            if (dmem[aPRODL[11:0]] !== 8'hFF) begin
                $fatal(1, "FAIL: [REQ_MULTIPLY] write_prodl: PRODL should be 0xFF, got 0x%02h",
                       dmem[aPRODL[11:0]]);
            end

            $display("  write_prodl PASSED");
        end
    endtask

    // ========================================================================
    // TEST: write_prodh
    // Verify that PRODH can be written directly through its SFR address.
    // ========================================================================
    task automatic test_write_prodh();
        begin
            test_num++;
            $display("Test %0d: write_prodh", test_num);

            rst_i = 1;
            repeat(5) @(posedge clk_i);
            rst_i = 0;
            repeat(5) @(posedge clk_i);

            // Write 0x3C to PRODH
            load_file_literal(aPRODH, 8'h3C);
            wait_idle();

            if (dmem[aPRODH[11:0]] !== 8'h3C) begin
                $fatal(1, "FAIL: [REQ_MULTIPLY] write_prodh: PRODH should be 0x3C, got 0x%02h",
                       dmem[aPRODH[11:0]]);
            end

            // Write 0xC3
            load_file_literal(aPRODH, 8'hC3);
            wait_idle();

            if (dmem[aPRODH[11:0]] !== 8'hC3) begin
                $fatal(1, "FAIL: [REQ_MULTIPLY] write_prodh: PRODH should be 0xC3, got 0x%02h",
                       dmem[aPRODH[11:0]]);
            end

            // Write 0x00
            load_file_literal(aPRODH, 8'h00);
            wait_idle();

            if (dmem[aPRODH[11:0]] !== 8'h00) begin
                $fatal(1, "FAIL: [REQ_MULTIPLY] write_prodh: PRODH should be 0x00, got 0x%02h",
                       dmem[aPRODH[11:0]]);
            end

            // Write 0xFF
            load_file_literal(aPRODH, 8'hFF);
            wait_idle();

            if (dmem[aPRODH[11:0]] !== 8'hFF) begin
                $fatal(1, "FAIL: [REQ_MULTIPLY] write_prodh: PRODH should be 0xFF, got 0x%02h",
                       dmem[aPRODH[11:0]]);
            end

            $display("  write_prodh PASSED");
        end
    endtask

    // ========================================================================
    // TEST: multiply_zero_operand
    // Test MULWF with zero operands: 0 * X = 0, X * 0 = 0, 0 * 0 = 0
    // ========================================================================
    task automatic test_multiply_zero_operand();
        begin
            test_num++;
            $display("Test %0d: multiply_zero_operand", test_num);

            rst_i = 1;
            repeat(5) @(posedge clk_i);
            rst_i = 0;
            repeat(5) @(posedge clk_i);

            // We need a file register to hold the second operand.
            // Use a general purpose register at address 0x0020 (outside SFR range)
            // First, set up BSR to access bank 0 (BSR=0)
            load_file_literal(aBSR, 8'h00);
            wait_idle();

            // Test 1: 0 * 0 = 0
            // WREG = 0, file_reg = 0
            load_wreg_literal(8'h00);
            load_file_literal(16'h0020, 8'h00);
            wait_idle();

            execute_mulwf(16'h0020);
            wait_idle();

            check_prod_regs(8'h00, 8'h00, "multiply_zero_operand: 0*0");

            // Test 2: 0 * 0x55 = 0
            load_wreg_literal(8'h00);
            load_file_literal(16'h0020, 8'h55);
            wait_idle();

            execute_mulwf(16'h0020);
            wait_idle();

            check_prod_regs(8'h00, 8'h00, "multiply_zero_operand: 0*0x55");

            // Test 3: 0x55 * 0 = 0
            load_wreg_literal(8'h55);
            load_file_literal(16'h0020, 8'h00);
            wait_idle();

            execute_mulwf(16'h0020);
            wait_idle();

            check_prod_regs(8'h00, 8'h00, "multiply_zero_operand: 0x55*0");

            // Test 4: 0xFF * 0 = 0
            load_wreg_literal(8'hFF);
            load_file_literal(16'h0020, 8'h00);
            wait_idle();

            execute_mulwf(16'h0020);
            wait_idle();

            check_prod_regs(8'h00, 8'h00, "multiply_zero_operand: 0xFF*0");

            // Test 5: 0 * 0xFF = 0
            load_wreg_literal(8'h00);
            load_file_literal(16'h0020, 8'hFF);
            wait_idle();

            execute_mulwf(16'h0020);
            wait_idle();

            check_prod_regs(8'h00, 8'h00, "multiply_zero_operand: 0*0xFF");

            $display("  multiply_zero_operand PASSED");
        end
    endtask

    // ========================================================================
    // TEST: multiply_nonzero_operands
    // Test MULWF with various non-zero operands
    // ========================================================================
    task automatic test_multiply_nonzero_operands();
        logic [7:0] op1, op2;
        logic [15:0] expected_product;
        begin
            test_num++;
            $display("Test %0d: multiply_nonzero_operands", test_num);

            rst_i = 1;
            repeat(5) @(posedge clk_i);
            rst_i = 0;
            repeat(5) @(posedge clk_i);

            load_file_literal(aBSR, 8'h00);
            wait_idle();

            // Test various operand pairs
            // Test 1: 0x03 * 0x05 = 0x000F
            op1 = 8'h03;
            op2 = 8'h05;
            expected_product = op1 * op2;
            load_wreg_literal(op1);
            load_file_literal(16'h0020, op2);
            wait_idle();
            execute_mulwf(16'h0020);
            wait_idle();
            check_prod_regs(expected_product[7:0], expected_product[15:8],
                           $sformatf("multiply_nonzero: 0x%02h*0x%02h", op1, op2));

            // Test 2: 0x12 * 0x34 = 0x03A8
            op1 = 8'h12;
            op2 = 8'h34;
            expected_product = op1 * op2;
            load_wreg_literal(op1);
            load_file_literal(16'h0020, op2);
            wait_idle();
            execute_mulwf(16'h0020);
            wait_idle();
            check_prod_regs(expected_product[7:0], expected_product[15:8],
                           $sformatf("multiply_nonzero: 0x%02h*0x%02h", op1, op2));

            // Test 3: 0x7F * 0x02 = 0x00FE
            op1 = 8'h7F;
            op2 = 8'h02;
            expected_product = op1 * op2;
            load_wreg_literal(op1);
            load_file_literal(16'h0020, op2);
            wait_idle();
            execute_mulwf(16'h0020);
            wait_idle();
            check_prod_regs(expected_product[7:0], expected_product[15:8],
                           $sformatf("multiply_nonzero: 0x%02h*0x%02h", op1, op2));

            // Test 4: 0x80 * 0x02 = 0x0100
            op1 = 8'h80;
            op2 = 8'h02;
            expected_product = op1 * op2;
            load_wreg_literal(op1);
            load_file_literal(16'h0020, op2);
            wait_idle();
            execute_mulwf(16'h0020);
            wait_idle();
            check_prod_regs(expected_product[7:0], expected_product[15:8],
                           $sformatf("multiply_nonzero: 0x%02h*0x%02h", op1, op2));

            // Test 5: 0xAB * 0xCD = 0x89EF (171*205=35055=0x88EF? Let's compute: 171*205=35055=0x88EF)
            op1 = 8'hAB;
            op2 = 8'hCD;
            expected_product = op1 * op2;
            load_wreg_literal(op1);
            load_file_literal(16'h0020, op2);
            wait_idle();
            execute_mulwf(16'h0020);
            wait_idle();
            check_prod_regs(expected_product[7:0], expected_product[15:8],
                           $sformatf("multiply_nonzero: 0x%02h*0x%02h", op1, op2));

            // Test 6: 0x55 * 0xAA = 0x3872 (85*170=14450=0x3872)
            op1 = 8'h55;
            op2 = 8'hAA;
            expected_product = op1 * op2;
            load_wreg_literal(op1);
            load_file_literal(16'h0020, op2);
            wait_idle();
            execute_mulwf(16'h0020);
            wait_idle();
            check_prod_regs(expected_product[7:0], expected_product[15:8],
                           $sformatf("multiply_nonzero: 0x%02h*0x%02h", op1, op2));

            // Test 7: 0x01 * 0x01 = 0x0001
            op1 = 8'h01;
            op2 = 8'h01;
            expected_product = op1 * op2;
            load_wreg_literal(op1);
            load_file_literal(16'h0020, op2);
            wait_idle();
            execute_mulwf(16'h0020);
            wait_idle();
            check_prod_regs(expected_product[7:0], expected_product[15:8],
                           $sformatf("multiply_nonzero: 0x%02h*0x%02h", op1, op2));

            $display("  multiply_nonzero_operands PASSED");
        end
    endtask

    // ========================================================================
    // TEST: multiply_maximum_operands
    // Test MULWF with maximum operands: 0xFF * 0xFF = 0xFE01
    // ========================================================================
    task automatic test_multiply_maximum_operands();
        begin
            test_num++;
            $display("Test %0d: multiply_maximum_operands", test_num);

            rst_i = 1;
            repeat(5) @(posedge clk_i);
            rst_i = 0;
            repeat(5) @(posedge clk_i);

            load_file_literal(aBSR, 8'h00);
            wait_idle();

            // 0xFF * 0xFF = 0xFE01
            load_wreg_literal(8'hFF);
            load_file_literal(16'h0020, 8'hFF);
            wait_idle();

            execute_mulwf(16'h0020);
            wait_idle();

            check_prod_regs(8'h01, 8'hFE, "multiply_maximum: 0xFF*0xFF");

            // Also test 0xFF * 0x01 = 0x00FF
            load_wreg_literal(8'hFF);
            load_file_literal(16'h0020, 8'h01);
            wait_idle();

            execute_mulwf(16'h0020);
            wait_idle();

            check_prod_regs(8'hFF, 8'h00, "multiply_maximum: 0xFF*0x01");

            // Test 0x01 * 0xFF = 0x00FF
            load_wreg_literal(8'h01);
            load_file_literal(16'h0020, 8'hFF);
            wait_idle();

            execute_mulwf(16'h0020);
            wait_idle();

            check_prod_regs(8'hFF, 8'h00, "multiply_maximum: 0x01*0xFF");

            $display("  multiply_maximum_operands PASSED");
        end
    endtask

    // ========================================================================
    // TEST: multiply_operation
    // Comprehensive test of multiply operation including interaction with
    // direct writes to PRODH/PRODL.
    // ========================================================================
    task automatic test_multiply_operation();
        logic [7:0] op1, op2;
        logic [15:0] expected_product;
        begin
            test_num++;
            $display("Test %0d: multiply_operation", test_num);

            rst_i = 1;
            repeat(5) @(posedge clk_i);
            rst_i = 0;
            repeat(5) @(posedge clk_i);

            load_file_literal(aBSR, 8'h00);
            wait_idle();

            // Test 1: Multiply, then verify PRODL/PRODH can still be written directly
            op1 = 8'h0A;
            op2 = 8'h14;
            expected_product = op1 * op2;  // 10*20=200=0x00C8
            load_wreg_literal(op1);
            load_file_literal(16'h0020, op2);
            wait_idle();
            execute_mulwf(16'h0020);
            wait_idle();
            check_prod_regs(expected_product[7:0], expected_product[15:8],
                           "multiply_operation: 0x0A*0x14");

            // Now overwrite PRODL directly
            load_file_literal(aPRODL, 8'hBB);
            wait_idle();
            if (dmem[aPRODL[11:0]] !== 8'hBB) begin
                $fatal(1, "FAIL: [REQ_MULTIPLY] multiply_operation: Direct PRODL write after multiply failed");
            end
            // PRODH should remain unchanged
            if (dmem[aPRODH[11:0]] !== expected_product[15:8]) begin
                $fatal(1, "FAIL: [REQ_MULTIPLY] multiply_operation: PRODH changed after PRODL write");
            end

            // Overwrite PRODH directly
            load_file_literal(aPRODH, 8'hCC);
            wait_idle();
            if (dmem[aPRODH[11:0]] !== 8'hCC) begin
                $fatal(1, "FAIL: [REQ_MULTIPLY] multiply_operation: Direct PRODH write failed");
            end
            // PRODL should remain as written
            if (dmem[aPRODL[11:0]] !== 8'hBB) begin
                $fatal(1, "FAIL: [REQ_MULTIPLY] multiply_operation: PRODL changed after PRODH write");
            end

            // Test 2: Multiply again after direct writes
            op1 = 8'h22;
            op2 = 8'h33;
            expected_product = op1 * op2;  // 34*51=1734=0x06C6
            load_wreg_literal(op1);
            load_file_literal(16'h0020, op2);
            wait_idle();
            execute_mulwf(16'h0020);
            wait_idle();
            check_prod_regs(expected_product[7:0], expected_product[15:8],
                           "multiply_operation: 0x22*0x33 after direct writes");

            // Test 3: Sequence of multiplies without reset
            op1 = 8'h10;
            op2 = 8'h10;
            expected_product = op1 * op2;  // 16*16=256=0x0100
            load_wreg_literal(op1);
            load_file_literal(16'h0020, op2);
            wait_idle();
            execute_mulwf(16'h0020);
            wait_idle();
            check_prod_regs(expected_product[7:0], expected_product[15:8],
                           "multiply_operation: 0x10*0x10");

            op1 = 8'h02;
            op2 = 8'h80;
            expected_product = op1 * op2;  // 2*128=256=0x0100
            load_wreg_literal(op1);
            load_file_literal(16'h0020, op2);
            wait_idle();
            execute_mulwf(16'h0020);
            wait_idle();
            check_prod_regs(expected_product[7:0], expected_product[15:8],
                           "multiply_operation: 0x02*0x80");

            // Test 4: Multiply with PRODL/PRODH pre-loaded with values
            // Pre-load PRODL=0x12, PRODH=0x34
            load_file_literal(aPRODL, 8'h12);
            load_file_literal(aPRODH, 8'h34);
            wait_idle();

            // Now multiply: 0x05 * 0x06 = 0x001E
            op1 = 8'h05;
            op2 = 8'h06;
            expected_product = op1 * op2;
            load_wreg_literal(op1);
            load_file_literal(16'h0020, op2);
            wait_idle();
            execute_mulwf(16'h0020);
            wait_idle();
            // The multiply should overwrite PRODL/PRODH completely
            check_prod_regs(expected_product[7:0], expected_product[15:8],
                           "multiply_operation: 0x05*0x06 overwrites pre-loaded values");

            $display("  multiply_operation PASSED");
        end
    endtask

endmodule
