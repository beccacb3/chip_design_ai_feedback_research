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

    // Opcode field constants
    localparam [3:0] MXALU_MUL   = 4'hF;
    localparam [3:0] MXALU_MOVLB = 4'hC;
    localparam [3:0] MXALU_IOR   = 4'h1;
    localparam [1:0] MXSRC_WREG  = 2'h0;
    localparam [1:0] MXSRC_FILE  = 2'h1;
    localparam [1:0] MXSRC_LIT   = 2'h3;
    localparam [1:0] MXTGT_WREG  = 2'h0;
    localparam [1:0] MXTGT_FILE  = 2'h1;
    localparam [1:0] MXDST_WREG  = 2'h2;
    localparam [1:0] MXDST_FILE  = 2'h3;
    localparam [2:0] MXSTA_NONE  = 3'h0;
    localparam [2:0] MXNPC_INC   = 3'h0;
    localparam [2:0] MXSKP_NON   = 3'h0;
    localparam [1:0] MXSTK_NONE  = 2'h0;
    localparam [1:0] MXSHA_NONE  = 2'h0;
    localparam [3:0] MXTBL_NOP   = 4'h0;
    localparam [1:0] MXBSR_NUL   = 2'h0;

    // Clock generation
    localparam CLK_PERIOD = 10;
    always #(CLK_PERIOD/2) clk_i = ~clk_i;

    // Instruction memory model
    logic [15:0] imem [0:1023];

    // Data memory model (captures dwb writes, serves dwb reads)
    logic [7:0] dmem [0:4095];

    // Shadow copy of SFR values for expected state tracking
    logic [7:0] shadow_prodl;
    logic [7:0] shadow_prodh;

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
    task automatic respond_iwb;
        iwb_ack_i <= 1;
        iwb_dat_i <= imem[iwb_adr_o[19:1]];
        @(posedge clk_i);
        iwb_ack_i <= 0;
    endtask

    task automatic respond_dwb;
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
        logic [15:0] result;
        begin
            result = {alu_op, src, tgt, dst, sta, npc, skp, stk, sha, tbl, bsr};
            encode_alu_op = result;
        end
    endfunction

    // ========================================================================
    // Helper: Load a literal value into WREG via MOVLW instruction
    // ========================================================================
    task automatic load_wreg_literal(input [7:0] val);
        logic [15:0] instr;
        begin
            instr = encode_alu_op(MXALU_MOVLB, MXSRC_LIT, MXTGT_WREG, MXDST_WREG,
                                  MXSTA_NONE, MXNPC_INC, MXSKP_NON,
                                  MXSTK_NONE, MXSHA_NONE, MXTBL_NOP, MXBSR_NUL);
            imem[0] = instr;
            imem[1] = {8'h00, val};
            imem[2] = 16'h0000;
            imem[3] = 16'h0000;

            repeat(4) begin
                @(posedge clk_i);
                if (iwb_stb_o && !iwb_ack_i) respond_iwb;
                if (dwb_stb_o && !dwb_ack_i) respond_dwb;
            end
        end
    endtask

    // ========================================================================
    // Helper: Store WREG to a file register (MOVWF)
    // ========================================================================
    task automatic store_wreg_to_file(input [15:0] addr);
        logic [15:0] instr;
        begin
            instr = encode_alu_op(MXALU_IOR, MXSRC_WREG, MXTGT_FILE, MXDST_FILE,
                                  MXSTA_NONE, MXNPC_INC, MXSKP_NON,
                                  MXSTK_NONE, MXSHA_NONE, MXTBL_NOP, MXBSR_NUL);
            imem[0] = instr;
            imem[1] = addr;
            imem[2] = 16'h0000;
            imem[3] = 16'h0000;

            repeat(4) begin
                @(posedge clk_i);
                if (iwb_stb_o && !iwb_ack_i) respond_iwb;
                if (dwb_stb_o && !dwb_ack_i) respond_dwb;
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
    // Helper: Read a file register into WREG (MOVF)
    // ========================================================================
    task automatic read_file_to_wreg(input [15:0] addr);
        logic [15:0] instr;
        begin
            instr = encode_alu_op(MXALU_IOR, MXSRC_FILE, MXTGT_WREG, MXDST_WREG,
                                  MXSTA_NONE, MXNPC_INC, MXSKP_NON,
                                  MXSTK_NONE, MXSHA_NONE, MXTBL_NOP, MXBSR_NUL);
            imem[0] = instr;
            imem[1] = addr;
            imem[2] = 16'h0000;
            imem[3] = 16'h0000;

            repeat(4) begin
                @(posedge clk_i);
                if (iwb_stb_o && !iwb_ack_i) respond_iwb;
                if (dwb_stb_o && !dwb_ack_i) respond_dwb;
            end
        end
    endtask

    // ========================================================================
    // Helper: Execute MULWF instruction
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
                if (iwb_stb_o && !iwb_ack_i) respond_iwb;
                if (dwb_stb_o && !dwb_ack_i) respond_dwb;
            end
        end
    endtask

    // ========================================================================
    // Helper: Wait for DUT to become idle
    // ========================================================================
    task automatic wait_idle;
        integer idle_count;
        begin
            idle_count = 0;
            while (idle_count < 10) begin
                @(posedge clk_i);
                if (iwb_stb_o && !iwb_ack_i) respond_iwb;
                if (dwb_stb_o && !dwb_ack_i) respond_dwb;
                if (!iwb_stb_o && !dwb_stb_o)
                    idle_count = idle_count + 1;
                else
                    idle_count = 0;
            end
        end
    endtask

    // ========================================================================
    // Helper: Read PRODL value by moving it to WREG, then storing to a
    // known GPR location, then checking dmem at that GPR location.
    // Returns the read value for verification.
    // ========================================================================
    task automatic read_sfr_to_gpr(input [15:0] sfr_addr, input [15:0] gpr_addr);
        begin
            // Read SFR into WREG
            read_file_to_wreg(sfr_addr);
            // Store WREG to GPR
            store_wreg_to_file(gpr_addr);
        end
    endtask

    // ========================================================================
    // Helper: Check PRODL and PRODH values by reading them through the DUT
    // and comparing against expected shadow values.
    // ========================================================================
    task automatic check_prod_regs_via_readback(
        input [7:0] exp_prodl,
        input [7:0] exp_prodh,
        input string context
    );
        logic [7:0] read_prodl;
        logic [7:0] read_prodh;
        begin
            // Read PRODL to GPR 0x30, PRODH to GPR 0x31
            read_sfr_to_gpr(aPRODL, 16'h0030);
            read_sfr_to_gpr(aPRODH, 16'h0031);
            wait_idle;

            read_prodl = dmem[16'h0030];
            read_prodh = dmem[16'h0031];

            if (read_prodl !== exp_prodl) begin
                $fatal(1, "FAIL: [REQ_MULTIPLY] %s: PRODL mismatch. Expected 0x%02h, got 0x%02h",
                       context, exp_prodl, read_prodl);
            end
            if (read_prodh !== exp_prodh) begin
                $fatal(1, "FAIL: [REQ_MULTIPLY] %s: PRODH mismatch. Expected 0x%02h, got 0x%02h",
                       context, exp_prodh, read_prodh);
            end
        end
    endtask

    // ========================================================================
    // Helper: Update shadow PRODL/PRODH after a direct SFR write
    // ========================================================================
    task automatic update_shadow_after_write(
        input [15:0] sfr_addr,
        input [7:0]  val
    );
        begin
            if (sfr_addr == aPRODL)
                shadow_prodl = val;
            else if (sfr_addr == aPRODH)
                shadow_prodh = val;
        end
    endtask

    // ========================================================================
    // Helper: Update shadow PRODL/PRODH after a multiply operation
    // ========================================================================
    task automatic update_shadow_after_multiply(
        input [7:0] op1,
        input [7:0] op2
    );
        logic [15:0] product;
        begin
            product = op1 * op2;
            shadow_prodl = product[7:0];
            shadow_prodh = product[15:8];
        end
    endtask

    // ========================================================================
    // Helper: Perform system reset and initialization
    // ========================================================================
    task automatic do_reset;
        begin
            rst_i = 1;
            repeat(5) @(posedge clk_i);
            rst_i = 0;
            repeat(5) @(posedge clk_i);
            // Initialize shadow state
            shadow_prodl = 8'h00;
            shadow_prodh = 8'h00;
            // Set BSR to 0
            load_file_literal(aBSR, 8'h00);
            wait_idle;
        end
    endtask

    // ========================================================================
    // TEST: write_prodl
    // ========================================================================
    task automatic test_write_prodl;
        begin
            test_num = test_num + 1;
            $display("Test %0d: write_prodl", test_num);

            do_reset;

            // Write 0x5A to PRODL
            load_file_literal(aPRODL, 8'h5A);
            update_shadow_after_write(aPRODL, 8'h5A);
            wait_idle;
            check_prod_regs_via_readback(shadow_prodl, shadow_prodh, "write_prodl: 0x5A");

            // Write 0xA5 to PRODL
            load_file_literal(aPRODL, 8'hA5);
            update_shadow_after_write(aPRODL, 8'hA5);
            wait_idle;
            check_prod_regs_via_readback(shadow_prodl, shadow_prodh, "write_prodl: 0xA5");

            // Write 0x00 to PRODL
            load_file_literal(aPRODL, 8'h00);
            update_shadow_after_write(aPRODL, 8'h00);
            wait_idle;
            check_prod_regs_via_readback(shadow_prodl, shadow_prodh, "write_prodl: 0x00");

            // Write 0xFF to PRODL
            load_file_literal(aPRODL, 8'hFF);
            update_shadow_after_write(aPRODL, 8'hFF);
            wait_idle;
            check_prod_regs_via_readback(shadow_prodl, shadow_prodh, "write_prodl: 0xFF");

            $display("  write_prodl PASSED");
        end
    endtask

    // ========================================================================
    // TEST: write_prodh
    // ========================================================================
    task automatic test_write_prodh;
        begin
            test_num = test_num + 1;
            $display("Test %0d: write_prodh", test_num);

            do_reset;

            // Write 0x3C to PRODH
            load_file_literal(aPRODH, 8'h3C);
            update_shadow_after_write(aPRODH, 8'h3C);
            wait_idle;
            check_prod_regs_via_readback(shadow_prodl, shadow_prodh, "write_prodh: 0x3C");

            // Write 0xC3 to PRODH
            load_file_literal(aPRODH, 8'hC3);
            update_shadow_after_write(aPRODH, 8'hC3);
            wait_idle;
            check_prod_regs_via_readback(shadow_prodl, shadow_prodh, "write_prodh: 0xC3");

            // Write 0x00 to PRODH
            load_file_literal(aPRODH, 8'h00);
            update_shadow_after_write(aPRODH, 8'h00);
            wait_idle;
            check_prod_regs_via_readback(shadow_prodl, shadow_prodh, "write_prodh: 0x00");

            // Write 0xFF to PRODH
            load_file_literal(aPRODH, 8'hFF);
            update_shadow_after_write(aPRODH, 8'hFF);
            wait_idle;
            check_prod_regs_via_readback(shadow_prodl, shadow_prodh, "write_prodh: 0xFF");

            $display("  write_prodh PASSED");
        end
    endtask

    // ========================================================================
    // TEST: multiply_zero_operand
    // ========================================================================
    task automatic test_multiply_zero_operand;
        begin
            test_num = test_num + 1;
            $display("Test %0d: multiply_zero_operand", test_num);

            do_reset;

            // Test 1: 0 * 0 = 0
            load_wreg_literal(8'h00);
            load_file_literal(16'h0020, 8'h00);
            wait_idle;
            execute_mulwf(16'h0020);
            update_shadow_after_multiply(8'h00, 8'h00);
            wait_idle;
            check_prod_regs_via_readback(shadow_prodl, shadow_prodh, "multiply_zero: 0*0");

            // Test 2: 0 * 0x55 = 0
            load_wreg_literal(8'h00);
            load_file_literal(16'h0020, 8'h55);
            wait_idle;
            execute_mulwf(16'h0020);
            update_shadow_after_multiply(8'h00, 8'h55);
            wait_idle;
            check_prod_regs_via_readback(shadow_prodl, shadow_prodh, "multiply_zero: 0*0x55");

            // Test 3: 0x55 * 0 = 0
            load_wreg_literal(8'h55);
            load_file_literal(16'h0020, 8'h00);
            wait_idle;
            execute_mulwf(16'h0020);
            update_shadow_after_multiply(8'h55, 8'h00);
            wait_idle;
            check_prod_regs_via_readback(shadow_prodl, shadow_prodh, "multiply_zero: 0x55*0");

            // Test 4: 0xFF * 0 = 0
            load_wreg_literal(8'hFF);
            load_file_literal(16'h0020, 8'h00);
            wait_idle;
            execute_mulwf(16'h0020);
            update_shadow_after_multiply(8'hFF, 8'h00);
            wait_idle;
            check_prod_regs_via_readback(shadow_prodl, shadow_prodh, "multiply_zero: 0xFF*0");

            // Test 5: 0 * 0xFF = 0
            load_wreg_literal(8'h00);
            load_file_literal(16'h0020, 8'hFF);
            wait_idle;
            execute_mulwf(16'h0020);
            update_shadow_after_multiply(8'h00, 8'hFF);
            wait_idle;
            check_prod_regs_via_readback(shadow_prodl, shadow_prodh, "multiply_zero: 0*0xFF");

            $display("  multiply_zero_operand PASSED");
        end
    endtask

    // ========================================================================
    // TEST: multiply_nonzero_operands
    // ========================================================================
    task automatic test_multiply_nonzero_operands;
        logic [7:0] op1;
        logic [7:0] op2;
        begin
            test_num = test_num + 1;
            $display("Test %0d: multiply_nonzero_operands", test_num);

            do_reset;

            // Test 1: 0x03 * 0x05 = 0x000F
            op1 = 8'h03;
            op2 = 8'h05;
            load_wreg_literal(op1);
            load_file_literal(16'h0020, op2);
            wait_idle;
            execute_mulwf(16'h0020);
            update_shadow_after_multiply(op1, op2);
            wait_idle;
            check_prod_regs_via_readback(shadow_prodl, shadow_prodh,
                                         $sformatf("nonzero: 0x%02h*0x%02h", op1, op2));

            // Test 2: 0x12 * 0x34 = 0x03A8
            op1 = 8'h12;
            op2 = 8'h34;
            load_wreg_literal(op1);
            load_file_literal(16'h0020, op2);
            wait_idle;
            execute_mulwf(16'h0020);
            update_shadow_after_multiply(op1, op2);
            wait_idle;
            check_prod_regs_via_readback(shadow_prodl, shadow_prodh,
                                         $sformatf("nonzero: 0x%02h*0x%02h", op1, op2));

            // Test 3: 0x7F * 0x02 = 0x00FE
            op1 = 8'h7F;
            op2 = 8'h02;
            load_wreg_literal(op1);
            load_file_literal(16'h0020, op2);
            wait_idle;
            execute_mulwf(16'h0020);
            update_shadow_after_multiply(op1, op2);
            wait_idle;
            check_prod_regs_via_readback(shadow_prodl, shadow_prodh,
                                         $sformatf("nonzero: 0x%02h*0x%02h", op1, op2));

            // Test 4: 0x80 * 0x02 = 0x0100
            op1 = 8'h80;
            op2 = 8'h02;
            load_wreg_literal(op1);
            load_file_literal(16'h0020, op2);
            wait_idle;
            execute_mulwf(16'h0020);
            update_shadow_after_multiply(op1, op2);
            wait_idle;
            check_prod_regs_via_readback(shadow_prodl, shadow_prodh,
                                         $sformatf("nonzero: 0x%02h*0x%02h", op1, op2));

            // Test 5: 0xAB * 0xCD
            op1 = 8'hAB;
            op2 = 8'hCD;
            load_wreg_literal(op1);
            load_file_literal(16'h0020, op2);
            wait_idle;
            execute_mulwf(16'h0020);
            update_shadow_after_multiply(op1, op2);
            wait_idle;
            check_prod_regs_via_readback(shadow_prodl, shadow_prodh,
                                         $sformatf("nonzero: 0x%02h*0x%02h", op1, op2));

            // Test 6: 0x55 * 0xAA
            op1 = 8'h55;
            op2 = 8'hAA;
            load_wreg_literal(op1);
            load_file_literal(16'h0020, op2);
            wait_idle;
            execute_mulwf(16'h0020);
            update_shadow_after_multiply(op1, op2);
            wait_idle;
            check_prod_regs_via_readback(shadow_prodl, shadow_prodh,
                                         $sformatf("nonzero: 0x%02h*0x%02h", op1, op2));

            // Test 7: 0x01 * 0x01 = 0x0001
            op1 = 8'h01;
            op2 = 8'h01;
            load_wreg_literal(op1);
            load_file_literal(16'h0020, op2);
            wait_idle;
            execute_mulwf(16'h0020);
            update_shadow_after_multiply(op1, op2);
            wait_idle;
            check_prod_regs_via_readback(shadow_prodl, shadow_prodh,
                                         $sformatf("nonzero: 0x%02h*0x%02h", op1, op2));

            $display("  multiply_nonzero_operands PASSED");
        end
    endtask

    // ========================================================================
    // TEST: multiply_maximum_operands
    // ========================================================================
    task automatic test_multiply_maximum_operands;
        begin
            test_num = test_num + 1;
            $display("Test %0d: multiply_maximum_operands", test_num);

            do_reset;

            // 0xFF * 0xFF = 0xFE01
            load_wreg_literal(8'hFF);
            load_file_literal(16'h0020, 8'hFF);
            wait_idle;
            execute_mulwf(16'h0020);
            update_shadow_after_multiply(8'hFF, 8'hFF);
            wait_idle;
            check_prod_regs_via_readback(shadow_prodl, shadow_prodh, "max: 0xFF*0xFF");

            // 0xFF * 0x01 = 0x00FF
            load_wreg_literal(8'hFF);
            load_file_literal(16'h0020, 8'h01);
            wait_idle;
            execute_mulwf(16'h0020);
            update_shadow_after_multiply(8'hFF, 8'h01);
            wait_idle;
            check_prod_regs_via_readback(shadow_prodl, shadow_prodh, "max: 0xFF*0x01");

            // 0x01 * 0xFF = 0x00FF
            load_wreg_literal(8'h01);
            load_file_literal(16'h0020, 8'hFF);
            wait_idle;
            execute_mulwf(16'h0020);
            update_shadow_after_multiply(8'h01, 8'hFF);
            wait_idle;
            check_prod_regs_via_readback(shadow_prodl, shadow_prodh, "max: 0x01*0xFF");

            $display("  multiply_maximum_operands PASSED");
        end
    endtask

    // ========================================================================
    // TEST: multiply_operation
    // Comprehensive test including interaction with direct writes
    // ========================================================================
    task automatic test_multiply_operation;
        logic [7:0] op1;
        logic [7:0] op2;
        begin
            test_num = test_num + 1;
            $display("Test %0d: multiply_operation", test_num);

            do_reset;

            // Test 1: Multiply, then verify PRODL/PRODH can still be written directly
            op1 = 8'h0A;
            op2 = 8'h14;
            load_wreg_literal(op1);
            load_file_literal(16'h0020, op2);
            wait_idle;
            execute_mulwf(16'h0020);
            update_shadow_after_multiply(op1, op2);
            wait_idle;
            check_prod_regs_via_readback(shadow_prodl, shadow_prodh, "op: 0x0A*0x14");

            // Now overwrite PRODL directly
            load_file_literal(aPRODL, 8'hBB);
            update_shadow_after_write(aPRODL, 8'hBB);
            wait_idle;
            check_prod_regs_via_readback(shadow_prodl, shadow_prodh, "op: direct PRODL write after multiply");

            // Overwrite PRODH directly
            load_file_literal(aPRODH, 8'hCC);
            update_shadow_after_write(aPRODH, 8'hCC);
            wait_idle;
            check_prod_regs_via_readback(shadow_prodl, shadow_prodh, "op: direct PRODH write after multiply");

            // Test 2: Multiply again after direct writes
            op1 = 8'h22;
            op2 = 8'h33;
            load_wreg_literal(op1);
            load_file_literal(16'h0020, op2);
            wait_idle;
            execute_mulwf(16'h0020);
            update_shadow_after_multiply(op1, op2);
            wait_idle;
            check_prod_regs_via_readback(shadow_prodl, shadow_prodh, "op: 0x22*0x33 after direct writes");

            // Test 3: Sequence of multiplies without reset
            op1 = 8'h10;
            op2 = 8'h10;
            load_wreg_literal(op1);
            load_file_literal(16'h0020, op2);
            wait_idle;
            execute_mulwf(16'h0020);
            update_shadow_after_multiply(op1, op2);
            wait_idle;
            check_prod_regs_via_readback(shadow_prodl, shadow_prodh, "op: 0x10*0x10");

            op1 = 8'h02;
            op2 = 8'h80;
            load_wreg_literal(op1);
            load_file_literal(16'h0020, op2);
            wait_idle;
            execute_mulwf(16'h0020);
            update_shadow_after_multiply(op1, op2);
            wait_idle;
            check_prod_regs_via_readback(shadow_prodl, shadow_prodh, "op: 0x02*0x80");

            // Test 4: Multiply with PRODL/PRODH pre-loaded with values
            load_file_literal(aPRODL, 8'h12);
            update_shadow_after_write(aPRODL, 8'h12);
            load_file_literal(aPRODH, 8'h34);
            update_shadow_after_write(aPRODH, 8'h34);
            wait_idle;

            // Now multiply: 0x05 * 0x06 = 0x001E (should overwrite pre-loaded values)
            op1 = 8'h05;
            op2 = 8'h06;
            load_wreg_literal(op1);
            load_file_literal(16'h0020, op2);
            wait_idle;
            execute_mulwf(16'h0020);
            update_shadow_after_multiply(op1, op2);
            wait_idle;
            check_prod_regs_via_readback(shadow_prodl, shadow_prodh, "op: 0x05*0x06 overwrites pre-loaded");

            $display("  multiply_operation PASSED");
        end
    endtask

endmodule
