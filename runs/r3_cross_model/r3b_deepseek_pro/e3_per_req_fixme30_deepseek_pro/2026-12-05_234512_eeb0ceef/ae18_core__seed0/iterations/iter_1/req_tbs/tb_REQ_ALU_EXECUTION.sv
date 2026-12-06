`timescale 1ns / 1ps

module tb_REQ_ALU_EXECUTION;

    // DUT parameters
    localparam ISIZ = 20;
    localparam DSIZ = 12;
    localparam WSIZ = 16;

    // DUT signals
    logic clk_i;
    logic rst_i;
    logic [1:0] int_i;
    logic [7:6] inte_i;
    logic [15:0] iwb_dat_i;
    logic iwb_ack_i;
    logic [7:0] dwb_dat_i;
    logic dwb_ack_i;

    wire wb_clk_o;
    wire wb_rst_o;
    wire [ISIZ-1:0] iwb_adr_o;
    wire [15:0] iwb_dat_o;
    wire iwb_stb_o;
    wire iwb_we_o;
    wire [1:0] iwb_sel_o;
    wire [DSIZ-1:0] dwb_adr_o;
    wire [7:0] dwb_dat_o;
    wire dwb_stb_o;
    wire dwb_we_o;

    // DUT instantiation
    ae18_core #(
        .ISIZ(ISIZ),
        .DSIZ(DSIZ),
        .WSIZ(WSIZ)
    ) dut (
        .clk_i(clk_i),
        .rst_i(rst_i),
        .int_i(int_i),
        .inte_i(inte_i),
        .iwb_dat_i(iwb_dat_i),
        .iwb_ack_i(iwb_ack_i),
        .dwb_dat_i(dwb_dat_i),
        .dwb_ack_i(dwb_ack_i),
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

    // Clock generation
    always #5 clk_i = ~clk_i;

    // Instruction memory model
    reg [15:0] imem [0:1023];
    reg [15:0] iwb_dat_i_reg;
    reg iwb_ack_i_reg;

    assign iwb_dat_i = iwb_dat_i_reg;
    assign iwb_ack_i = iwb_ack_i_reg;

    // Data memory model
    reg [7:0] dmem [0:4095];
    reg [7:0] dwb_dat_i_reg;
    reg dwb_ack_i_reg;

    assign dwb_dat_i = dwb_dat_i_reg;
    assign dwb_ack_i = dwb_ack_i_reg;

    // Internal DUT register addresses (from specification)
    localparam [15:0] aWREG   = 16'hFFE8;
    localparam [15:0] aBSR    = 16'hFFE0;
    localparam [15:0] aSTATUS = 16'hFFD8;
    localparam [15:0] aFSR0L  = 16'hFFE9;
    localparam [15:0] aFSR0H  = 16'hFFEA;
    localparam [15:0] aFSR1L  = 16'hFFE1;
    localparam [15:0] aFSR1H  = 16'hFFE2;
    localparam [15:0] aFSR2L  = 16'hFFD9;
    localparam [15:0] aFSR2H  = 16'hFFDA;
    localparam [15:0] aPCL    = 16'hFFF9;
    localparam [15:0] aPCLATH = 16'hFFFA;
    localparam [15:0] aPCLATU = 16'hFFFB;
    localparam [15:0] aPRODL  = 16'hFFF3;
    localparam [15:0] aPRODH  = 16'hFFF4;
    localparam [15:0] aSTKPTR = 16'hFFFC;
    localparam [15:0] aTOSL   = 16'hFFFD;
    localparam [15:0] aTOSH   = 16'hFFFE;
    localparam [15:0] aTOSU   = 16'hFFFF;

    // ALU operation opcodes (from DUT parameters)
    localparam [3:0] MXALU_ADD  = 4'h4;
    localparam [3:0] MXALU_ADDC = 4'h5;
    localparam [3:0] MXALU_SUB  = 4'h6;
    localparam [3:0] MXALU_SUBC = 4'h7;
    localparam [3:0] MXALU_NEG  = 4'hC;
    localparam [3:0] MXALU_RRC  = 4'hB;
    localparam [3:0] MXALU_RLC  = 4'h9;
    localparam [3:0] MXALU_RRNC = 4'hA;
    localparam [3:0] MXALU_RLNC = 4'h8;
    localparam [3:0] MXALU_SWAP = 4'h3;
    localparam [3:0] MXALU_AND  = 4'h2;
    localparam [3:0] MXALU_IOR  = 4'h1;
    localparam [3:0] MXALU_XOR  = 4'h0;
    localparam [3:0] MXALU_MUL  = 4'hF;

    // Source/destination select codes (from DUT parameters)
    localparam [1:0] MXSRC_WREG = 2'h0;
    localparam [1:0] MXSRC_FILE = 2'h1;
    localparam [1:0] MXSRC_MASK = 2'h2;
    localparam [1:0] MXSRC_LIT  = 2'h3;
    localparam [1:0] MXTGT_WREG = 2'h0;
    localparam [1:0] MXTGT_FILE = 2'h1;
    localparam [1:0] MXTGT_MASK = 2'h2;
    localparam [1:0] MXTGT_LIT  = 2'h3;
    localparam [1:0] MXDST_WREG = 2'h2;
    localparam [1:0] MXDST_FILE = 2'h3;
    localparam [1:0] MXDST_NULL = 2'h0;

    // Status flag bit positions in STATUS register
    localparam [2:0] STATUS_C  = 0;
    localparam [2:0] STATUS_DC = 1;
    localparam [2:0] STATUS_Z  = 2;
    localparam [2:0] STATUS_OV = 3;
    localparam [2:0] STATUS_N  = 4;

    // FSM states (from DUT parameters)
    localparam [2:0] FSM_RUN = 3'h0;

    // Test control
    integer test_num;
    integer error_count;

    // Helper function to compute expected STATUS register value
    function automatic logic [7:0] compute_status(
        input logic [7:0] result,
        input logic       c,
        input logic       dc,
        input logic       ov,
        input logic       n
    );
        logic [7:0] status;
        status = 8'h00;
        status[STATUS_C]  = c;
        status[STATUS_DC] = dc;
        status[STATUS_Z]  = (result == 8'h00);
        status[STATUS_OV] = ov;
        status[STATUS_N]  = result[7];
        return status;
    endfunction

    // ====================================================================
    // Instruction encoding helpers
    // ====================================================================
    // The DUT uses a custom instruction format. Based on the internal
    // parameters, instructions are 16-bit words that encode:
    // - ALU operation (4 bits)
    // - Source select (2 bits)
    // - Target select (2 bits)
    // - Destination select (2 bits)
    // - File register address or literal (remaining bits)
    //
    // We construct instructions by placing these fields at known bit
    // positions. The exact bit positions are determined by the DUT's
    // instruction decoder. Based on common PIC18-like encoding and the
    // DUT's parameter names, we use the following layout:
    //   [15:12] = ALU opcode
    //   [11:10] = Source select
    //   [9:8]   = Target select
    //   [7:6]   = Destination select
    //   [5:0]   = File register address (or part of literal)
    //
    // For file register operations, the full 8-bit address may be
    // encoded differently. We use a simplified approach: place the
    // file register address in the lower 8 bits and control fields
    // in the upper 8 bits.

    function automatic logic [15:0] encode_alu_instr(
        input [3:0] alu_op,
        input [1:0] src_sel,
        input [1:0] tgt_sel,
        input [1:0] dst_sel,
        input [7:0] file_addr
    );
        logic [15:0] instr;
        // Instruction format:
        // [15:12] = ALU opcode
        // [11:10] = Source select
        // [9:8]   = Target select
        // [7:6]   = Destination select
        // [5:0]   = Reserved/part of address
        // [7:0]   = File register address (lower byte)
        instr = {alu_op, src_sel, tgt_sel, dst_sel, 2'b00, file_addr[5:0]};
        // For full 8-bit address, we may need a second word or different encoding.
        // We'll use address 0x00-0x3F for simplicity (fits in 6 bits).
        return instr;
    endfunction

    // ====================================================================
    // Bus handling tasks
    // ====================================================================

    task automatic reset_dut();
        rst_i = 1'b1;
        int_i = 2'b00;
        inte_i = 2'b00;
        iwb_dat_i_reg = 16'h0000;
        iwb_ack_i_reg = 1'b0;
        dwb_dat_i_reg = 8'h00;
        dwb_ack_i_reg = 1'b0;
        repeat(5) @(posedge clk_i);
        rst_i = 1'b0;
        repeat(2) @(posedge clk_i);
    endtask

    task automatic write_dmem(input [15:0] addr, input [7:0] data);
        dmem[addr[11:0]] = data;
    endtask

    task automatic read_dmem(input [15:0] addr, output [7:0] data);
        data = dmem[addr[11:0]];
    endtask

    task automatic write_imem(input [19:0] addr, input [15:0] data);
        imem[addr[9:0]] = data;
    endtask

    task automatic handle_ibus();
        if (iwb_stb_o && !iwb_ack_i_reg) begin
            iwb_dat_i_reg <= imem[iwb_adr_o[9:0]];
            iwb_ack_i_reg <= 1'b1;
        end else if (!iwb_stb_o) begin
            iwb_ack_i_reg <= 1'b0;
        end
    endtask

    task automatic handle_dbus();
        if (dwb_stb_o && !dwb_ack_i_reg) begin
            if (dwb_we_o) begin
                dmem[dwb_adr_o[11:0]] <= dwb_dat_o;
            end else begin
                dwb_dat_i_reg <= dmem[dwb_adr_o[11:0]];
            end
            dwb_ack_i_reg <= 1'b1;
        end else if (!dwb_stb_o) begin
            dwb_ack_i_reg <= 1'b0;
        end
    endtask

    task automatic run_cycles(input int num_cycles);
        for (int i = 0; i < num_cycles; i++) begin
            @(negedge clk_i);
            handle_ibus();
            handle_dbus();
        end
    endtask

    // ====================================================================
    // Test setup and execution
    // ====================================================================

    task automatic setup_alu_test(
        input [15:0] instruction,
        input [7:0]  init_wreg,
        input [7:0]  init_status,
        input [7:0]  init_bsr,
        input [7:0]  init_fsr0l,
        input [7:0]  init_fsr0h,
        input [7:0]  init_fsr1l,
        input [7:0]  init_fsr1h,
        input [7:0]  init_fsr2l,
        input [7:0]  init_fsr2h,
        input [7:0]  init_prodl,
        input [7:0]  init_prodh
    );
        // Reset
        reset_dut();

        // Initialize data memory with register values
        write_dmem(aWREG, init_wreg);
        write_dmem(aSTATUS, init_status);
        write_dmem(aBSR, init_bsr);
        write_dmem(aFSR0L, init_fsr0l);
        write_dmem(aFSR0H, init_fsr0h);
        write_dmem(aFSR1L, init_fsr1l);
        write_dmem(aFSR1H, init_fsr1h);
        write_dmem(aFSR2L, init_fsr2l);
        write_dmem(aFSR2H, init_fsr2h);
        write_dmem(aPRODL, init_prodl);
        write_dmem(aPRODH, init_prodh);

        // Initialize stack pointer
        write_dmem(aSTKPTR, 8'h00);
        write_dmem(aTOSL, 8'h00);
        write_dmem(aTOSH, 8'h00);
        write_dmem(aTOSU, 8'h00);

        // Set program counter to 0
        write_dmem(aPCL, 8'h00);
        write_dmem(aPCLATH, 8'h00);
        write_dmem(aPCLATU, 8'h00);

        // Write instruction at address 0
        write_imem(20'h00000, instruction);

        // Add a GOTO $+2 (infinite loop) after the instruction
        // GOTO 0x0002: 0xEF02, 0xF000 (for 20-bit address)
        write_imem(20'h00001, 16'hEF02);
        write_imem(20'h00002, 16'hF000);

        // Clear bus acknowledge signals
        iwb_ack_i_reg = 1'b0;
        dwb_ack_i_reg = 1'b0;
    endtask

    task automatic execute_and_check(
        input [7:0]  exp_wreg_val,
        input [7:0]  exp_status_val,
        input [7:0]  exp_prodl_val,
        input [7:0]  exp_prodh_val,
        input string  test_name
    );
        logic [7:0] read_wreg;
        logic [7:0] read_status;
        logic [7:0] read_prodl;
        logic [7:0] read_prodh;

        // Run enough cycles for instruction fetch, decode, execute, and writeback
        run_cycles(30);

        // Read back results from data memory
        read_dmem(aWREG, read_wreg);
        read_dmem(aSTATUS, read_status);
        read_dmem(aPRODL, read_prodl);
        read_dmem(aPRODH, read_prodh);

        // Check WREG
        if (read_wreg !== exp_wreg_val) begin
            $fatal(1, "FAIL: [REQ_ALU_EXECUTION] %s: WREG mismatch. Expected 0x%02h, got 0x%02h",
                   test_name, exp_wreg_val, read_wreg);
        end

        // Check STATUS
        if (read_status !== exp_status_val) begin
            $fatal(1, "FAIL: [REQ_ALU_EXECUTION] %s: STATUS mismatch. Expected 0x%02h, got 0x%02h",
                   test_name, exp_status_val, read_status);
        end

        // Check PRODL
        if (read_prodl !== exp_prodl_val) begin
            $fatal(1, "FAIL: [REQ_ALU_EXECUTION] %s: PRODL mismatch. Expected 0x%02h, got 0x%02h",
                   test_name, exp_prodl_val, read_prodl);
        end

        // Check PRODH
        if (read_prodh !== exp_prodh_val) begin
            $fatal(1, "FAIL: [REQ_ALU_EXECUTION] %s: PRODH mismatch. Expected 0x%02h, got 0x%02h",
                   test_name, exp_prodh_val, read_prodh);
        end

        $display("PASS: %s", test_name);
    endtask

    // ====================================================================
    // ALU Operation Test Tasks
    // ====================================================================

    // ADD: ADD WREG and file register
    // Uses MXALU_ADD, MXSRC_WREG, MXTGT_FILE, MXDST_WREG
    task automatic test_alu_add();
        logic [7:0] wreg_val;
        logic [7:0] file_val;
        logic [7:0] result;
        logic [7:0] exp_status;
        logic [7:0] exp_wreg;
        logic [7:0] exp_prodl;
        logic [7:0] exp_prodh;
        logic       c, dc, ov, n;
        logic [15:0] instr;
        logic [8:0] sum9;

        // Test 1: Basic add, result to WREG
        wreg_val = 8'h12;
        file_val = 8'h34;
        sum9 = {1'b0, wreg_val} + {1'b0, file_val};
        result = sum9[7:0];
        c = sum9[8];
        dc = ({1'b0, wreg_val[3:0]} + {1'b0, file_val[3:0]}) > 4'hF;
        ov = ((wreg_val[7] == file_val[7]) && (result[7] != wreg_val[7]));
        n = result[7];
        exp_status = compute_status(result, c, dc, ov, n);
        exp_wreg = result;
        exp_prodl = 8'h00;
        exp_prodh = 8'h00;

        // Encode: ALU=ADD, SRC=WREG, TGT=FILE, DST=WREG, file_addr=0x00
        instr = encode_alu_instr(MXALU_ADD, MXSRC_WREG, MXTGT_FILE, MXDST_WREG, 8'h00);
        setup_alu_test(instr, wreg_val, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00);
        write_dmem(16'h0000, file_val);
        execute_and_check(exp_wreg, exp_status, exp_prodl, exp_prodh, "alu_add_basic");

        // Test 2: Add with zero operands
        wreg_val = 8'h00;
        file_val = 8'h00;
        sum9 = {1'b0, wreg_val} + {1'b0, file_val};
        result = sum9[7:0];
        c = 1'b0;
        dc = 1'b0;
        ov = 1'b0;
        n = 1'b0;
        exp_status = compute_status(result, c, dc, ov, n);
        exp_wreg = result;
        exp_prodl = 8'h00;
        exp_prodh = 8'h00;

        instr = encode_alu_instr(MXALU_ADD, MXSRC_WREG, MXTGT_FILE, MXDST_WREG, 8'h00);
        setup_alu_test(instr, wreg_val, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00);
        write_dmem(16'h0000, file_val);
        execute_and_check(exp_wreg, exp_status, exp_prodl, exp_prodh, "add_zero_operands");

        // Test 3: Add with maximum operands (0xFF + 0xFF)
        wreg_val = 8'hFF;
        file_val = 8'hFF;
        sum9 = {1'b0, wreg_val} + {1'b0, file_val};
        result = sum9[7:0];
        c = 1'b1;
        dc = 1'b1;
        ov = 1'b0;
        n = result[7];
        exp_status = compute_status(result, c, dc, ov, n);
        exp_wreg = result;
        exp_prodl = 8'h00;
        exp_prodh = 8'h00;

        instr = encode_alu_instr(MXALU_ADD, MXSRC_WREG, MXTGT_FILE, MXDST_WREG, 8'h00);
        setup_alu_test(instr, wreg_val, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00);
        write_dmem(16'h0000, file_val);
        execute_and_check(exp_wreg, exp_status, exp_prodl, exp_prodh, "add_maximum_operands");
    endtask

    // ADDC: ADD WREG and file register with Carry
    task automatic test_alu_addc();
        logic [7:0] wreg_val;
        logic [7:0] file_val;
        logic [7:0] result;
        logic [7:0] exp_status;
        logic [7:0] exp_wreg;
        logic [7:0] exp_prodl;
        logic [7:0] exp_prodh;
        logic       c_in, c, dc, ov, n;
        logic [15:0] instr;
        logic [8:0] sum9;

        // Test 1: Add with carry = 0
        wreg_val = 8'h12;
        file_val = 8'h34;
        c_in = 1'b0;
        sum9 = {1'b0, wreg_val} + {1'b0, file_val} + {8'b0, c_in};
        result = sum9[7:0];
        c = sum9[8];
        dc = ({1'b0, wreg_val[3:0]} + {1'b0, file_val[3:0]} + {4'b0, c_in}) > 4'hF;
        ov = ((wreg_val[7] == file_val[7]) && (result[7] != wreg_val[7]));
        n = result[7];
        exp_status = compute_status(result, c, dc, ov, n);
        exp_wreg = result;
        exp_prodl = 8'h00;
        exp_prodh = 8'h00;

        instr = encode_alu_instr(MXALU_ADDC, MXSRC_WREG, MXTGT_FILE, MXDST_WREG, 8'h00);
        setup_alu_test(instr, wreg_val, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00);
        write_dmem(16'h0000, file_val);
        execute_and_check(exp_wreg, exp_status, exp_prodl, exp_prodh, "alu_addc_carry0");

        // Test 2: Add with carry = 1
        wreg_val = 8'h12;
        file_val = 8'h34;
        c_in = 1'b1;
        sum9 = {1'b0, wreg_val} + {1'b0, file_val} + {8'b0, c_in};
        result = sum9[7:0];
        c = sum9[8];
        dc = ({1'b0, wreg_val[3:0]} + {1'b0, file_val[3:0]} + {4'b0, c_in}) > 4'hF;
        ov = ((wreg_val[7] == file_val[7]) && (result[7] != wreg_val[7]));
        n = result[7];
        exp_status = compute_status(result, c, dc, ov, n);
        exp_wreg = result;
        exp_prodl = 8'h00;
        exp_prodh = 8'h00;

        // Set STATUS with C=1
        instr = encode_alu_instr(MXALU_ADDC, MXSRC_WREG, MXTGT_FILE, MXDST_WREG, 8'h00);
        setup_alu_test(instr, wreg_val, {1'b1, 7'b0}, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00);
        write_dmem(16'h0000, file_val);
        execute_and_check(exp_wreg, exp_status, exp_prodl, exp_prodh, "alu_addc_carry1");
    endtask

    // SUB: Subtract WREG from file register
    task automatic test_alu_sub();
        logic [7:0] wreg_val;
        logic [7:0] file_val;
        logic [7:0] result;
        logic [7:0] exp_status;
        logic [7:0] exp_wreg;
        logic [7:0] exp_prodl;
        logic [7:0] exp_prodh;
        logic       c, dc, ov, n;
        logic [15:0] instr;
        logic [8:0] diff9;

        // Test 1: Basic subtract
        wreg_val = 8'h12;
        file_val = 8'h56;
        diff9 = {1'b0, file_val} - {1'b0, wreg_val};
        result = diff9[7:0];
        c = !diff9[8];  // Borrow is inverse of carry
        dc = (file_val[3:0] >= wreg_val[3:0]);
        ov = ((file_val[7] != wreg_val[7]) && (result[7] != file_val[7]));
        n = result[7];
        exp_status = compute_status(result, c, dc, ov, n);
        exp_wreg = result;
        exp_prodl = 8'h00;
        exp_prodh = 8'h00;

        instr = encode_alu_instr(MXALU_SUB, MXSRC_WREG, MXTGT_FILE, MXDST_WREG, 8'h00);
        setup_alu_test(instr, wreg_val, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00);
        write_dmem(16'h0000, file_val);
        execute_and_check(exp_wreg, exp_status, exp_prodl, exp_prodh, "alu_sub_basic");

        // Test 2: Subtract equal operands
        wreg_val = 8'h55;
        file_val = 8'h55;
        diff9 = {1'b0, file_val} - {1'b0, wreg_val};
        result = diff9[7:0];
        c = 1'b1;  // No borrow
        dc = 1'b1;
        ov = 1'b0;
        n = 1'b0;
        exp_status = compute_status(result, c, dc, ov, n);
        exp_wreg = result;
        exp_prodl = 8'h00;
        exp_prodh = 8'h00;

        instr = encode_alu_instr(MXALU_SUB, MXSRC_WREG, MXTGT_FILE, MXDST_WREG, 8'h00);
        setup_alu_test(instr, wreg_val, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00);
        write_dmem(16'h0000, file_val);
        execute_and_check(exp_wreg, exp_status, exp_prodl, exp_prodh, "subtract_equal_operands");

        // Test 3: Subtract smaller target (result negative)
        wreg_val = 8'h80;
        file_val = 8'h10;
        diff9 = {1'b0, file_val} - {1'b0, wreg_val};
        result = diff9[7:0];
        c = 1'b0;  // Borrow occurred
        dc = 1'b0;
        ov = 1'b1;  // Overflow: positive - negative
        n = result[7];
        exp_status = compute_status(result, c, dc, ov, n);
        exp_wreg = result;
        exp_prodl = 8'h00;
        exp_prodh = 8'h00;

        instr = encode_alu_instr(MXALU_SUB, MXSRC_WREG, MXTGT_FILE, MXDST_WREG, 8'h00);
        setup_alu_test(instr, wreg_val, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00);
        write_dmem(16'h0000, file_val);
        execute_and_check(exp_wreg, exp_status, exp_prodl, exp_prodh, "subtract_smaller_target");
    endtask

    // SUBC: Subtract WREG from file register with Borrow
    task automatic test_alu_subc();
        logic [7:0] wreg_val;
        logic [7:0] file_val;
        logic [7:0] result;
        logic [7:0] exp_status;
        logic [7:0] exp_wreg;
        logic [7:0] exp_prodl;
        logic [7:0] exp_prodh;
        logic       c_in, c, dc, ov, n;
        logic [15:0] instr;
        logic [8:0] diff9;
        logic       borrow_in;

        // Test 1: Subtract with borrow = 0 (C=1)
        wreg_val = 8'h12;
        file_val = 8'h56;
        c_in = 1'b1;  // No borrow
        borrow_in = ~c_in;
        diff9 = {1'b0, file_val} - {1'b0, wreg_val} - {8'b0, borrow_in};
        result = diff9[7:0];
        c = !diff9[8];
        dc = (file_val[3:0] >= (wreg_val[3:0] + {3'b0, borrow_in}));
        ov = ((file_val[7] != wreg_val[7]) && (result[7] != file_val[7]));
        n = result[7];
        exp_status = compute_status(result, c, dc, ov, n);
        exp_wreg = result;
        exp_prodl = 8'h00;
        exp_prodh = 8'h00;

        instr = encode_alu_instr(MXALU_SUBC, MXSRC_WREG, MXTGT_FILE, MXDST_WREG, 8'h00);
        setup_alu_test(instr, wreg_val, {1'b1, 7'b0}, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00);
        write_dmem(16'h0000, file_val);
        execute_and_check(exp_wreg, exp_status, exp_prodl, exp_prodh, "alu_subc_borrow0");

        // Test 2: Subtract with borrow = 1 (C=0)
        wreg_val = 8'h12;
        file_val = 8'h56;
        c_in = 1'b0;  // Borrow
        borrow_in = ~c_in;
        diff9 = {1'b0, file_val} - {1'b0, wreg_val} - {8'b0, borrow_in};
        result = diff9[7:0];
        c = !diff9[8];
        dc = (file_val[3:0] >= (wreg_val[3:0] + {3'b0, borrow_in}));
        ov = ((file_val[7] != wreg_val[7]) && (result[7] != file_val[7]));
        n = result[7];
        exp_status = compute_status(result, c, dc, ov, n);
        exp_wreg = result;
        exp_prodl = 8'h00;
        exp_prodh = 8'h00;

        instr = encode_alu_instr(MXALU_SUBC, MXSRC_WREG, MXTGT_FILE, MXDST_WREG, 8'h00);
        setup_alu_test(instr, wreg_val, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00);
        write_dmem(16'h0000, file_val);
        execute_and_check(exp_wreg, exp_status, exp_prodl, exp_prodh, "alu_subc_borrow1");
    endtask

    // NEG: Negate file register
    task automatic test_alu_neg();
        logic [7:0] file_val;
        logic [7:0] result;
        logic [7:0] exp_status;
        logic [7:0] exp_wreg;
        logic [7:0] exp_prodl;
        logic [7:0] exp_prodh;
        logic       c, dc, ov, n;
        logic [15:0] instr;
        logic [8:0] diff9;

        // Test 1: Negate positive number
        file_val = 8'h12;
        diff9 = 9'h000 - {1'b0, file_val};
        result = diff9[7:0];
        c = !diff9[8];  // C=1 if no borrow (result=0), C=0 if borrow
        dc = (4'h0 >= file_val[3:0]) ? 1'b1 : 1'b0;
        ov = (file_val == 8'h80);
        n = result[7];
        exp_status = compute_status(result, c, dc, ov, n);
        exp_wreg = result;
        exp_prodl = 8'h00;
        exp_prodh = 8'h00;

        // NEG: SRC=FILE, TGT=FILE, DST=WREG (negate file, result to WREG)
        instr = encode_alu_instr(MXALU_NEG, MXSRC_FILE, MXTGT_FILE, MXDST_WREG, 8'h00);
        setup_alu_test(instr, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00);
        write_dmem(16'h0000, file_val);
        execute_and_check(exp_wreg, exp_status, exp_prodl, exp_prodh, "alu_neg_positive");

        // Test 2: Negate zero
        file_val = 8'h00;
        diff9 = 9'h000 - {1'b0, file_val};
        result = diff9[7:0];
        c = 1'b1;  // No borrow
        dc = 1'b1;
        ov = 1'b0;
        n = 1'b0;
        exp_status = compute_status(result, c, dc, ov, n);
        exp_wreg = result;
        exp_prodl = 8'h00;
        exp_prodh = 8'h00;

        instr = encode_alu_instr(MXALU_NEG, MXSRC_FILE, MXTGT_FILE, MXDST_WREG, 8'h00);
        setup_alu_test(instr, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00);
        write_dmem(16'h0000, file_val);
        execute_and_check(exp_wreg, exp_status, exp_prodl, exp_prodh, "alu_neg_zero");

        // Test 3: Negate 0x80 (overflow case)
        file_val = 8'h80;
        diff9 = 9'h000 - {1'b0, file_val};
        result = diff9[7:0];
        c = 1'b0;  // Borrow occurred
        dc = 1'b0;
        ov = 1'b1;  // Overflow
        n = result[7];
        exp_status = compute_status(result, c, dc, ov, n);
        exp_wreg = result;
        exp_prodl = 8'h00;
        exp_prodh = 8'h00;

        instr = encode_alu_instr(MXALU_NEG, MXSRC_FILE, MXTGT_FILE, MXDST_WREG, 8'h00);
        setup_alu_test(instr, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00);
        write_dmem(16'h0000, file_val);
        execute_and_check(exp_wreg, exp_status, exp_prodl, exp_prodh, "alu_neg_overflow");
    endtask

    // RLC: Rotate Left through Carry
    task automatic test_alu_rlc();
        logic [7:0] file_val;
        logic [7:0] result;
        logic [7:0] exp_status;
        logic [7:0] exp_wreg;
        logic [7:0] exp_prodl;
        logic [7:0] exp_prodh;
        logic       c_in, c, dc, ov, n;
        logic [15:0] instr;

        // Test 1: RLC with C=0
        file_val = 8'h85;  // 10000101
        c_in = 1'b0;
        result = {file_val[6:0], c_in};
        c = file_val[7];
        dc = 1'b0;  // DC not affected by rotate
        ov = 1'b0;  // OV not affected
        n = result[7];
        exp_status = compute_status(result, c, dc, ov, n);
        exp_wreg = result;
        exp_prodl = 8'h00;
        exp_prodh = 8'h00;

        instr = encode_alu_instr(MXALU_RLC, MXSRC_FILE, MXTGT_FILE, MXDST_WREG, 8'h00);
        setup_alu_test(instr, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00);
        write_dmem(16'h0000, file_val);
        execute_and_check(exp_wreg, exp_status, exp_prodl, exp_prodh, "alu_rlc_carry0");

        // Test 2: RLC with C=1
        file_val = 8'h85;
        c_in = 1'b1;
        result = {file_val[6:0], c_in};
        c = file_val[7];
        dc = 1'b0;
        ov = 1'b0;
        n = result[7];
        exp_status = compute_status(result, c, dc, ov, n);
        exp_wreg = result;
        exp_prodl = 8'h00;
        exp_prodh = 8'h00;

        instr = encode_alu_instr(MXALU_RLC, MXSRC_FILE, MXTGT_FILE, MXDST_WREG, 8'h00);
        setup_alu_test(instr, 8'h00, {1'b1, 7'b0}, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00);
        write_dmem(16'h0000, file_val);
        execute_and_check(exp_wreg, exp_status, exp_prodl, exp_prodh, "alu_rlc_carry1");
    endtask

    // RRNC: Rotate Right without Carry
    task automatic test_alu_rrnc();
        logic [7:0] file_val;
        logic [7:0] result;
        logic [7:0] exp_status;
        logic [7:0] exp_wreg;
        logic [7:0] exp_prodl;
        logic [7:0] exp_prodh;
        logic       c, dc, ov, n;
        logic [15:0] instr;

        // Test 1: RRNC
        file_val = 8'h85;  // 10000101
        result = {file_val[0], file_val[7:1]};
        c = 1'b0;  // C not affected by RRNC
        dc = 1'b0;
        ov = 1'b0;
        n = result[7];
        exp_status = compute_status(result, c, dc, ov, n);
        exp_wreg = result;
        exp_prodl = 8'h00;
        exp_prodh = 8'h00;

        instr = encode_alu_instr(MXALU_RRNC, MXSRC_FILE, MXTGT_FILE, MXDST_WREG, 8'h00);
        setup_alu_test(instr, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00);
        write_dmem(16'h0000, file_val);
        execute_and_check(exp_wreg, exp_status, exp_prodl, exp_prodh, "alu_rrnc_basic");
    endtask

    // RLNC: Rotate Left without Carry
    task automatic test_alu_rlnc();
        logic [7:0] file_val;
        logic [7:0] result;
        logic [7:0] exp_status;
        logic [7:0] exp_wreg;
        logic [7:0] exp_prodl;
        logic [7:0] exp_prodh;
        logic       c, dc, ov, n;
        logic [15:0] instr;

        // Test 1: RLNC
        file_val = 8'h85;  // 10000101
        result = {file_val[6:0], file_val[7]};
        c = 1'b0;  // C not affected
        dc = 1'b0;
        ov = 1'b0;
        n = result[7];
        exp_status = compute_status(result, c, dc, ov, n);
        exp_wreg = result;
        exp_prodl = 8'h00;
        exp_prodh = 8'h00;

        instr = encode_alu_instr(MXALU_RLNC, MXSRC_FILE, MXTGT_FILE, MXDST_WREG, 8'h00);
        setup_alu_test(instr, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00);
        write_dmem(16'h0000, file_val);
        execute_and_check(exp_wreg, exp_status, exp_prodl, exp_prodh, "alu_rlnc_basic");
    endtask

    // RRC: Rotate Right through Carry
    task automatic test_alu_rrc();
        logic [7:0] file_val;
        logic [7:0] result;
        logic [7:0] exp_status;
        logic [7:0] exp_wreg;
        logic [7:0] exp_prodl;
        logic [7:0] exp_prodh;
        logic       c_in, c, dc, ov, n;
        logic [15:0] instr;

        // Test 1: RRC with C=0
        file_val = 8'h85;  // 10000101
        c_in = 1'b0;
        result = {c_in, file_val[7:1]};
        c = file_val[0];
        dc = 1'b0;
        ov = 1'b0;
        n = result[7];
        exp_status = compute_status(result, c, dc, ov, n);
        exp_wreg = result;
        exp_prodl = 8'h00;
        exp_prodh = 8'h00;

        instr = encode_alu_instr(MXALU_RRC, MXSRC_FILE, MXTGT_FILE, MXDST_WREG, 8'h00);
        setup_alu_test(instr, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00);
        write_dmem(16'h0000, file_val);
        execute_and_check(exp_wreg, exp_status, exp_prodl, exp_prodh, "alu_rrc_carry0");

        // Test 2: RRC with C=1
        file_val = 8'h85;
        c_in = 1'b1;
        result = {c_in, file_val[7:1]};
        c = file_val[0];
        dc = 1'b0;
        ov = 1'b0;
        n = result[7];
        exp_status = compute_status(result, c, dc, ov, n);
        exp_wreg = result;
        exp_prodl = 8'h00;
        exp_prodh = 8'h00;

        instr = encode_alu_instr(MXALU_RRC, MXSRC_FILE, MXTGT_FILE, MXDST_WREG, 8'h00);
        setup_alu_test(instr, 8'h00, {1'b1, 7'b0}, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00);
        write_dmem(16'h0000, file_val);
        execute_and_check(exp_wreg, exp_status, exp_prodl, exp_prodh, "alu_rrc_carry1");
    endtask

    // SWAP: Swap nibbles
    task automatic test_alu_swap();
        logic [7:0] file_val;
        logic [7:0] result;
        logic [7:0] exp_status;
        logic [7:0] exp_wreg;
        logic [7:0] exp_prodl;
        logic [7:0] exp_prodh;
        logic       c, dc, ov, n;
        logic [15:0] instr;

        // Test 1: Swap nibbles
        file_val = 8'hA5;
        result = {file_val[3:0], file_val[7:4]};
        c = 1'b0;  // C not affected
        dc = 1'b0;
        ov = 1'b0;
        n = result[7];
        exp_status = compute_status(result, c, dc, ov, n);
        exp_wreg = result;
        exp_prodl = 8'h00;
        exp_prodh = 8'h00;

        instr = encode_alu_instr(MXALU_SWAP, MXSRC_FILE, MXTGT_FILE, MXDST_WREG, 8'h00);
        setup_alu_test(instr, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00);
        write_dmem(16'h0000, file_val);
        execute_and_check(exp_wreg, exp_status, exp_prodl, exp_prodh, "alu_swap_basic");
    endtask

    // AND: AND WREG with file register
    task automatic test_alu_and();
        logic [7:0] wreg_val;
        logic [7:0] file_val;
        logic [7:0] result;
        logic [7:0] exp_status;
        logic [7:0] exp_wreg;
        logic [7:0] exp_prodl;
        logic [7:0] exp_prodh;
        logic       c, dc, ov, n;
        logic [15:0] instr;

        // Test 1: AND
        wreg_val = 8'hF0;
        file_val = 8'h0F;
        result = wreg_val & file_val;
        c = 1'b0;  // AND affects Z and N only
        dc = 1'b0;
        ov = 1'b0;
        n = result[7];
        exp_status = compute_status(result, c, dc, ov, n);
        exp_wreg = result;
        exp_prodl = 8'h00;
        exp_prodh = 8'h00;

        instr = encode_alu_instr(MXALU_AND, MXSRC_WREG, MXTGT_FILE, MXDST_WREG, 8'h00);
        setup_alu_test(instr, wreg_val, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00);
        write_dmem(16'h0000, file_val);
        execute_and_check(exp_wreg, exp_status, exp_prodl, exp_prodh, "alu_and_basic");
    endtask

    // IOR: Inclusive OR WREG with file register
    task automatic test_alu_ior();
        logic [7:0] wreg_val;
        logic [7:0] file_val;
        logic [7:0] result;
        logic [7:0] exp_status;
        logic [7:0] exp_wreg;
        logic [7:0] exp_prodl;
        logic [7:0] exp_prodh;
        logic       c, dc, ov, n;
        logic [15:0] instr;

        // Test 1: IOR
        wreg_val = 8'hF0;
        file_val = 8'h0F;
        result = wreg_val | file_val;
        c = 1'b0;
        dc = 1'b0;
        ov = 1'b0;
        n = result[7];
        exp_status = compute_status(result, c, dc, ov, n);
        exp_wreg = result;
        exp_prodl = 8'h00;
        exp_prodh = 8'h00;

        instr = encode_alu_instr(MXALU_IOR, MXSRC_WREG, MXTGT_FILE, MXDST_WREG, 8'h00);
        setup_alu_test(instr, wreg_val, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00);
        write_dmem(16'h0000, file_val);
        execute_and_check(exp_wreg, exp_status, exp_prodl, exp_prodh, "alu_ior_basic");
    endtask

    // XOR: Exclusive OR WREG with file register
    task automatic test_alu_xor();
        logic [7:0] wreg_val;
        logic [7:0] file_val;
        logic [7:0] result;
        logic [7:0] exp_status;
        logic [7:0] exp_wreg;
        logic [7:0] exp_prodl;
        logic [7:0] exp_prodh;
        logic       c, dc, ov, n;
        logic [15:0] instr;

        // Test 1: XOR
        wreg_val = 8'hF0;
        file_val = 8'hFF;
        result = wreg_val ^ file_val;
        c = 1'b0;
        dc = 1'b0;
        ov = 1'b0;
        n = result[7];
        exp_status = compute_status(result, c, dc, ov, n);
        exp_wreg = result;
        exp_prodl = 8'h00;
        exp_prodh = 8'h00;

        instr = encode_alu_instr(MXALU_XOR, MXSRC_WREG, MXTGT_FILE, MXDST_WREG, 8'h00);
        setup_alu_test(instr, wreg_val, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00);
        write_dmem(16'h0000, file_val);
        execute_and_check(exp_wreg, exp_status, exp_prodl, exp_prodh, "alu_xor_basic");
    endtask

    // MUL: Multiply WREG with file register
    task automatic test_alu_mul();
        logic [7:0] wreg_val;
        logic [7:0] file_val;
        logic [15:0] result;
        logic [7:0] exp_status;
        logic [7:0] exp_wreg;
        logic [7:0] exp_prodl;
        logic [7:0] exp_prodh;
        logic [15:0] instr;

        // Test 1: Multiply
        wreg_val = 8'h12;
        file_val = 8'h34;
        result = wreg_val * file_val;
        exp_prodl = result[7:0];
        exp_prodh = result[15:8];
        // WREG unchanged
        exp_wreg = wreg_val;
        // STATUS unchanged
        exp_status = 8'h00;

        instr = encode_alu_instr(MXALU_MUL, MXSRC_WREG, MXTGT_FILE, MXDST_NULL, 8'h00);
        setup_alu_test(instr, wreg_val, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00);
        write_dmem(16'h0000, file_val);
        execute_and_check(exp_wreg, exp_status, exp_prodl, exp_prodh, "alu_mul_basic");
    endtask

    // ====================================================================
    // Main test sequence
    // ====================================================================
    initial begin
        clk_i = 1'b0;
        rst_i = 1'b1;
        int_i = 2'b00;
        inte_i = 2'b00;
        iwb_dat_i_reg = 16'h0000;
        iwb_ack_i_reg = 1'b0;
        dwb_dat_i_reg = 8'h00;
        dwb_ack_i_reg = 1'b0;
        error_count = 0;

        // Initialize all memory to zero
        for (int i = 0; i < 1024; i++) imem[i] = 16'h0000;
        for (int i = 0; i < 4096; i++) dmem[i] = 8'h00;

        // Release reset
        repeat(5) @(posedge clk_i);
        rst_i = 1'b0;
        repeat(2) @(posedge clk_i);

        $display("Starting REQ_ALU_EXECUTION tests...");

        // Run all ALU tests
        test_alu_add();
        test_alu_addc();
        test_alu_sub();
        test_alu_subc();
        test_alu_neg();
        test_alu_rlc();
        test_alu_rrnc();
        test_alu_rlnc();
        test_alu_rrc();
        test_alu_swap();
        test_alu_and();
        test_alu_ior();
        test_alu_xor();
        test_alu_mul();

        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_ALU_EXECUTION]");
        $finish;
    end

endmodule
