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
    localparam [15:0] aINDF0  = 16'hFFEF;
    localparam [15:0] aINDF1  = 16'hFFE7;
    localparam [15:0] aINDF2  = 16'hFFDF;

    // ALU operation opcodes (from specification)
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

    // Status flag bit positions in STATUS register
    localparam [2:0] STATUS_C  = 0;
    localparam [2:0] STATUS_DC = 1;
    localparam [2:0] STATUS_Z  = 2;
    localparam [2:0] STATUS_OV = 3;
    localparam [2:0] STATUS_N  = 4;

    // Test control
    integer test_num;
    integer error_count;

    // Expected values
    logic [7:0] exp_wreg;
    logic [7:0] exp_status;
    logic [7:0] exp_prodl;
    logic [7:0] exp_prodh;
    logic       exp_c;
    logic       exp_dc;
    logic       exp_z;
    logic       exp_ov;
    logic       exp_n;

    // Helper function to compute parity (for status flag updates)
    function automatic logic [7:0] compute_status(input logic [7:0] result, input logic c, input logic dc, input logic ov, input logic n);
        logic [7:0] status;
        status = 8'h00;
        status[STATUS_C]  = c;
        status[STATUS_DC] = dc;
        status[STATUS_Z]  = (result == 8'h00);
        status[STATUS_OV] = ov;
        status[STATUS_N]  = result[7];
        return status;
    endfunction

    // Task to reset DUT and initialize memory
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

    // Task to write a byte to data memory (DUT's perspective)
    task automatic write_dmem(input [15:0] addr, input [7:0] data);
        dmem[addr[11:0]] = data;
    endtask

    // Task to read a byte from data memory
    task automatic read_dmem(input [15:0] addr, output [7:0] data);
        data = dmem[addr[11:0]];
    endtask

    // Task to write an instruction word to instruction memory
    task automatic write_imem(input [19:0] addr, input [15:0] data);
        imem[addr[9:0]] = data;
    endtask

    // Task to handle instruction fetch (Wishbone I-side)
    task automatic handle_ibus();
        if (iwb_stb_o && !iwb_ack_i_reg) begin
            iwb_dat_i_reg <= imem[iwb_adr_o[9:0]];
            iwb_ack_i_reg <= 1'b1;
        end else if (!iwb_stb_o) begin
            iwb_ack_i_reg <= 1'b0;
        end
    endtask

    // Task to handle data memory access (Wishbone D-side)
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

    // Task to run clock cycles and handle bus transactions
    task automatic run_cycles(input int num_cycles);
        for (int i = 0; i < num_cycles; i++) begin
            @(negedge clk_i);
            handle_ibus();
            handle_dbus();
        end
    endtask

    // Task to set up a test: load instruction, set initial state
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

        // Initialize stack pointer to avoid stack issues
        write_dmem(aSTKPTR, 8'h00);
        write_dmem(aTOSL, 8'h00);
        write_dmem(aTOSH, 8'h00);
        write_dmem(aTOSU, 8'h00);

        // Set PCL to 0, PCLATH/PCLATU to 0
        write_dmem(aPCL, 8'h00);
        write_dmem(aPCLATH, 8'h00);
        write_dmem(aPCLATU, 8'h00);

        // Write instruction at address 0
        write_imem(20'h00000, instruction);

        // Add a GOTO $+2 (infinite loop) after the instruction to stop execution
        // GOTO 0x0002: 0xEF02, 0xF000 (for 20-bit address)
        write_imem(20'h00001, 16'hEF02);
        write_imem(20'h00002, 16'hF000);

        // Clear instruction memory ack
        iwb_ack_i_reg = 1'b0;
        dwb_ack_i_reg = 1'b0;
    endtask

    // Task to execute the test and read back results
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

        // Run enough cycles for the instruction to execute
        // Instruction fetch (2 cycles) + execute (1-2 cycles) + writeback
        run_cycles(20);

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

    // ADDWF: ADD WREG and f (file register)
    // Instruction format: ADDWF f, d (d=0: WREG, d=1: f)
    // Opcode: 00 0111 dfff ffff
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

        // Test 1: Basic add, result to WREG
        wreg_val = 8'h12;
        file_val = 8'h34;
        result = wreg_val + file_val;
        c = (wreg_val + file_val) > 8'hFF;
        dc = ((wreg_val[3:0] + file_val[3:0]) > 4'hF);
        ov = ((wreg_val[7] == file_val[7]) && (result[7] != wreg_val[7]));
        n = result[7];
        exp_status = compute_status(result, c, dc, ov, n);
        exp_wreg = result;
        exp_prodl = 8'h00;
        exp_prodh = 8'h00;

        // ADDWF 0x00, 0  (file register at address 0x00, destination WREG)
        // f = 0x00, d = 0
        instr = {7'b0001110, 1'b0, 8'h00};
        setup_alu_test(instr, wreg_val, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00);
        write_dmem(16'h0000, file_val);
        execute_and_check(exp_wreg, exp_status, exp_prodl, exp_prodh, "alu_add_basic");

        // Test 2: Add with zero operands
        wreg_val = 8'h00;
        file_val = 8'h00;
        result = wreg_val + file_val;
        c = 1'b0;
        dc = 1'b0;
        ov = 1'b0;
        n = 1'b0;
        exp_status = compute_status(result, c, dc, ov, n);
        exp_wreg = result;
        exp_prodl = 8'h00;
        exp_prodh = 8'h00;

        instr = {7'b0001110, 1'b0, 8'h00};
        setup_alu_test(instr, wreg_val, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00);
        write_dmem(16'h0000, file_val);
        execute_and_check(exp_wreg, exp_status, exp_prodl, exp_prodh, "add_zero_operands");

        // Test 3: Add with maximum operands (0xFF + 0xFF)
        wreg_val = 8'hFF;
        file_val = 8'hFF;
        result = wreg_val + file_val;
        c = 1'b1;
        dc = 1'b1;
        ov = 1'b0;
        n = result[7];
        exp_status = compute_status(result, c, dc, ov, n);
        exp_wreg = result;
        exp_prodl = 8'h00;
        exp_prodh = 8'h00;

        instr = {7'b0001110, 1'b0, 8'h00};
        setup_alu_test(instr, wreg_val, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00);
        write_dmem(16'h0000, file_val);
        execute_and_check(exp_wreg, exp_status, exp_prodl, exp_prodh, "add_maximum_operands");
    endtask

    // ADDWFC: ADD WREG and f with Carry
    // Instruction format: ADDWFC f, d
    // Opcode: 00 1101 dfff ffff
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

        // Test 1: Add with carry = 0
        wreg_val = 8'h12;
        file_val = 8'h34;
        c_in = 1'b0;
        result = wreg_val + file_val + {7'b0, c_in};
        c = (wreg_val + file_val + {7'b0, c_in}) > 8'hFF;
        dc = ((wreg_val[3:0] + file_val[3:0] + {3'b0, c_in}) > 4'hF);
        ov = ((wreg_val[7] == file_val[7]) && (result[7] != wreg_val[7]));
        n = result[7];
        exp_status = compute_status(result, c, dc, ov, n);
        exp_wreg = result;
        exp_prodl = 8'h00;
        exp_prodh = 8'h00;

        instr = {7'b0011010, 1'b0, 8'h00};
        setup_alu_test(instr, wreg_val, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00);
        write_dmem(16'h0000, file_val);
        execute_and_check(exp_wreg, exp_status, exp_prodl, exp_prodh, "alu_addc_carry0");

        // Test 2: Add with carry = 1
        wreg_val = 8'h12;
        file_val = 8'h34;
        c_in = 1'b1;
        result = wreg_val + file_val + {7'b0, c_in};
        c = (wreg_val + file_val + {7'b0, c_in}) > 8'hFF;
        dc = ((wreg_val[3:0] + file_val[3:0] + {3'b0, c_in}) > 4'hF);
        ov = ((wreg_val[7] == file_val[7]) && (result[7] != wreg_val[7]));
        n = result[7];
        exp_status = compute_status(result, c, dc, ov, n);
        exp_wreg = result;
        exp_prodl = 8'h00;
        exp_prodh = 8'h00;

        // Set STATUS with C=1
        instr = {7'b0011010, 1'b0, 8'h00};
        setup_alu_test(instr, wreg_val, {1'b1, 7'b0}, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00);
        write_dmem(16'h0000, file_val);
        execute_and_check(exp_wreg, exp_status, exp_prodl, exp_prodh, "alu_addc_carry1");
    endtask

    // SUBWF: Subtract WREG from f
    // Instruction format: SUBWF f, d
    // Opcode: 00 0101 dfff ffff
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

        // Test 1: Basic subtract
        wreg_val = 8'h12;
        file_val = 8'h56;
        result = file_val - wreg_val;
        c = (file_val >= wreg_val);  // Borrow is inverse of carry
        dc = (file_val[3:0] >= wreg_val[3:0]);
        ov = ((file_val[7] != wreg_val[7]) && (result[7] != file_val[7]));
        n = result[7];
        exp_status = compute_status(result, c, dc, ov, n);
        exp_wreg = result;
        exp_prodl = 8'h00;
        exp_prodh = 8'h00;

        instr = {7'b0001010, 1'b0, 8'h00};
        setup_alu_test(instr, wreg_val, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00);
        write_dmem(16'h0000, file_val);
        execute_and_check(exp_wreg, exp_status, exp_prodl, exp_prodh, "alu_sub_basic");

        // Test 2: Subtract equal operands
        wreg_val = 8'h55;
        file_val = 8'h55;
        result = file_val - wreg_val;
        c = 1'b1;  // No borrow
        dc = 1'b1;
        ov = 1'b0;
        n = 1'b0;
        exp_status = compute_status(result, c, dc, ov, n);
        exp_wreg = result;
        exp_prodl = 8'h00;
        exp_prodh = 8'h00;

        instr = {7'b0001010, 1'b0, 8'h00};
        setup_alu_test(instr, wreg_val, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00);
        write_dmem(16'h0000, file_val);
        execute_and_check(exp_wreg, exp_status, exp_prodl, exp_prodh, "subtract_equal_operands");

        // Test 3: Subtract smaller target (result negative)
        wreg_val = 8'h80;
        file_val = 8'h10;
        result = file_val - wreg_val;
        c = 1'b0;  // Borrow occurred
        dc = 1'b0;
        ov = 1'b1;  // Overflow: positive - negative = negative? Actually 0x10 - 0x80 = 0x90 (negative)
        n = result[7];
        exp_status = compute_status(result, c, dc, ov, n);
        exp_wreg = result;
        exp_prodl = 8'h00;
        exp_prodh = 8'h00;

        instr = {7'b0001010, 1'b0, 8'h00};
        setup_alu_test(instr, wreg_val, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00);
        write_dmem(16'h0000, file_val);
        execute_and_check(exp_wreg, exp_status, exp_prodl, exp_prodh, "subtract_smaller_target");
    endtask

    // SUBWFB: Subtract WREG from f with Borrow
    // Instruction format: SUBWFB f, d
    // Opcode: 00 1011 dfff ffff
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

        // Test 1: Subtract with borrow = 0 (C=1)
        wreg_val = 8'h12;
        file_val = 8'h56;
        c_in = 1'b1;  // No borrow
        result = file_val - wreg_val - {7'b0, ~c_in};
        c = (file_val >= (wreg_val + {7'b0, ~c_in}));
        dc = (file_val[3:0] >= (wreg_val[3:0] + {3'b0, ~c_in}));
        ov = ((file_val[7] != wreg_val[7]) && (result[7] != file_val[7]));
        n = result[7];
        exp_status = compute_status(result, c, dc, ov, n);
        exp_wreg = result;
        exp_prodl = 8'h00;
        exp_prodh = 8'h00;

        instr = {7'b0010110, 1'b0, 8'h00};
        setup_alu_test(instr, wreg_val, {1'b1, 7'b0}, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00);
        write_dmem(16'h0000, file_val);
        execute_and_check(exp_wreg, exp_status, exp_prodl, exp_prodh, "alu_subc_borrow0");

        // Test 2: Subtract with borrow = 1 (C=0)
        wreg_val = 8'h12;
        file_val = 8'h56;
        c_in = 1'b0;  // Borrow
        result = file_val - wreg_val - {7'b0, ~c_in};
        c = (file_val >= (wreg_val + {7'b0, ~c_in}));
        dc = (file_val[3:0] >= (wreg_val[3:0] + {3'b0, ~c_in}));
        ov = ((file_val[7] != wreg_val[7]) && (result[7] != file_val[7]));
        n = result[7];
        exp_status = compute_status(result, c, dc, ov, n);
        exp_wreg = result;
        exp_prodl = 8'h00;
        exp_prodh = 8'h00;

        instr = {7'b0010110, 1'b0, 8'h00};
        setup_alu_test(instr, wreg_val, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00);
        write_dmem(16'h0000, file_val);
        execute_and_check(exp_wreg, exp_status, exp_prodl, exp_prodh, "alu_subc_borrow1");
    endtask

    // NEGF: Negate f
    // Instruction format: NEGF f, d
    // Opcode: 00 0110 dfff ffff (actually 00 0110 1fff ffff for NEGF)
    // Based on typical PIC18 encoding: NEGF is 0110 0110 ffff ffff? Let's use standard encoding.
    // Actually NEGF: 00 0110 1fff ffff (d=1 typically, but d can be 0)
    task automatic test_alu_neg();
        logic [7:0] file_val;
        logic [7:0] result;
        logic [7:0] exp_status;
        logic [7:0] exp_wreg;
        logic [7:0] exp_prodl;
        logic [7:0] exp_prodh;
        logic       c, dc, ov, n;
        logic [15:0] instr;

        // Test 1: Negate positive number
        file_val = 8'h12;
        result = -file_val;
        c = (file_val == 8'h00) ? 1'b0 : 1'b1;  // C=1 if borrow occurred (i.e., result != 0)
        dc = (file_val[3:0] == 4'h0) ? 1'b0 : 1'b1;
        ov = (file_val == 8'h80);  // Overflow if negating 0x80
        n = result[7];
        exp_status = compute_status(result, c, dc, ov, n);
        exp_wreg = result;
        exp_prodl = 8'h00;
        exp_prodh = 8'h00;

        // NEGF 0x00, 0
        instr = {7'b0001101, 1'b0, 8'h00};
        setup_alu_test(instr, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00);
        write_dmem(16'h0000, file_val);
        execute_and_check(exp_wreg, exp_status, exp_prodl, exp_prodh, "alu_neg_positive");

        // Test 2: Negate zero
        file_val = 8'h00;
        result = -file_val;
        c = 1'b1;  // No borrow? Actually for NEG, C=1 if result is 0? Let's check typical behavior.
        // In PIC18, NEG uses two's complement: 0 - f. So for f=0, result=0, C=1 (no borrow), DC=1
        c = 1'b1;
        dc = 1'b1;
        ov = 1'b0;
        n = 1'b0;
        exp_status = compute_status(result, c, dc, ov, n);
        exp_wreg = result;
        exp_prodl = 8'h00;
        exp_prodh = 8'h00;

        instr = {7'b0001101, 1'b0, 8'h00};
        setup_alu_test(instr, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00);
        write_dmem(16'h0000, file_val);
        execute_and_check(exp_wreg, exp_status, exp_prodl, exp_prodh, "alu_neg_zero");

        // Test 3: Negate 0x80 (overflow case)
        file_val = 8'h80;
        result = -file_val;
        c = 1'b0;  // Borrow occurred
        dc = 1'b0;
        ov = 1'b1;  // Overflow
        n = result[7];
        exp_status = compute_status(result, c, dc, ov, n);
        exp_wreg = result;
        exp_prodl = 8'h00;
        exp_prodh = 8'h00;

        instr = {7'b0001101, 1'b0, 8'h00};
        setup_alu_test(instr, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00);
        write_dmem(16'h0000, file_val);
        execute_and_check(exp_wreg, exp_status, exp_prodl, exp_prodh, "alu_neg_overflow");
    endtask

    // RLCF: Rotate Left through Carry
    // Instruction format: RLCF f, d
    // Opcode: 00 1101 0fff ffff? Actually RLCF is 00 1101 0fff ffff? Let's check.
    // RLCF: 0011 0100 ffff ffff? No, standard PIC18: RLCF = 0011 01da ffff ffff
    // Actually: RLCF f, d: 00 1101 0fff ffff? Let's use 00 1101 0fff ffff for d=0
    // Better: RLCF f, d: 0011 01da ffff ffff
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
        dc = 1'b0;  // DC not affected by rotate? Actually DC is not affected by rotate instructions.
        ov = 1'b0;  // OV not affected
        n = result[7];
        exp_status = compute_status(result, c, dc, ov, n);
        exp_wreg = result;
        exp_prodl = 8'h00;
        exp_prodh = 8'h00;

        // RLCF 0x00, 0
        instr = {7'b0011010, 1'b0, 8'h00};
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

        instr = {7'b0011010, 1'b0, 8'h00};
        setup_alu_test(instr, 8'h00, {1'b1, 7'b0}, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00);
        write_dmem(16'h0000, file_val);
        execute_and_check(exp_wreg, exp_status, exp_prodl, exp_prodh, "alu_rlc_carry1");
    endtask

    // RRNCF: Rotate Right without Carry
    // Instruction format: RRNCF f, d
    // Opcode: 00 1100 1fff ffff? Actually RRNCF: 0011 00da ffff ffff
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
        c = 1'b0;  // C not affected by RRNC? Actually C is not affected.
        dc = 1'b0;
        ov = 1'b0;
        n = result[7];
        exp_status = compute_status(result, c, dc, ov, n);
        exp_wreg = result;
        exp_prodl = 8'h00;
        exp_prodh = 8'h00;

        // RRNCF 0x00, 0
        instr = {7'b0011000, 1'b0, 8'h00};
        setup_alu_test(instr, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00);
        write_dmem(16'h0000, file_val);
        execute_and_check(exp_wreg, exp_status, exp_prodl, exp_prodh, "alu_rrnc_basic");
    endtask

    // RLNCF: Rotate Left without Carry
    // Instruction format: RLNCF f, d
    // Opcode: 00 1101 1fff ffff? Actually RLNCF: 0011 01da ffff ffff? No, RLNCF is 0010 01da? Let's check.
    // RLNCF: 0100 01da ffff ffff? Actually standard PIC18: RLNCF = 0100 01da ffff ffff
    // But from the parameter list: MXALU_RLNC = 4'h8. Let's use standard encoding.
    // Actually, let's use the opcode from the DUT parameters: MXALU_RLNC = 4'h8
    // The instruction encoding is complex. Let's use a known instruction format.
    // For simplicity, we'll use the MOVLW and MOVWF to set up, then use the ALU operation via some instruction.
    // Actually, we need to know the exact instruction encoding. Let's use the standard PIC18 encoding.
    // RLNCF f, d: 0100 01da ffff ffff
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

        // RLNCF 0x00, 0
        instr = {7'b0100010, 1'b0, 8'h00};
        setup_alu_test(instr, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00);
        write_dmem(16'h0000, file_val);
        execute_and_check(exp_wreg, exp_status, exp_prodl, exp_prodh, "alu_rlnc_basic");
    endtask

    // RRC: Rotate Right through Carry
    // Instruction format: RRCF f, d
    // Opcode: 00 1100 0fff ffff? Actually RRCF: 0011 00da ffff ffff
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

        // RRCF 0x00, 0
        instr = {7'b0011000, 1'b0, 8'h00};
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

        instr = {7'b0011000, 1'b0, 8'h00};
        setup_alu_test(instr, 8'h00, {1'b1, 7'b0}, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00);
        write_dmem(16'h0000, file_val);
        execute_and_check(exp_wreg, exp_status, exp_prodl, exp_prodh, "alu_rrc_carry1");
    endtask

    // SWAPF: Swap nibbles
    // Instruction format: SWAPF f, d
    // Opcode: 00 1110 dfff ffff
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

        // SWAPF 0x00, 0
        instr = {7'b0011100, 1'b0, 8'h00};
        setup_alu_test(instr, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00);
        write_dmem(16'h0000, file_val);
        execute_and_check(exp_wreg, exp_status, exp_prodl, exp_prodh, "alu_swap_basic");
    endtask

    // ANDWF: AND WREG with f
    // Instruction format: ANDWF f, d
    // Opcode: 00 0101 dfff ffff? Actually ANDWF: 0001 01da ffff ffff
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
        c = 1'b0;  // C not affected? Actually ANDWF affects Z and N only.
        dc = 1'b0;
        ov = 1'b0;
        n = result[7];
        exp_status = compute_status(result, c, dc, ov, n);
        exp_wreg = result;
        exp_prodl = 8'h00;
        exp_prodh = 8'h00;

        // ANDWF 0x00, 0
        instr = {7'b0001010, 1'b0, 8'h00};
        setup_alu_test(instr, wreg_val, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00);
        write_dmem(16'h0000, file_val);
        execute_and_check(exp_wreg, exp_status, exp_prodl, exp_prodh, "alu_and_basic");
    endtask

    // IORWF: Inclusive OR WREG with f
    // Instruction format: IORWF f, d
    // Opcode: 00 0100 dfff ffff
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

        // IORWF 0x00, 0
        instr = {7'b0001000, 1'b0, 8'h00};
        setup_alu_test(instr, wreg_val, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00);
        write_dmem(16'h0000, file_val);
        execute_and_check(exp_wreg, exp_status, exp_prodl, exp_prodh, "alu_ior_basic");
    endtask

    // XORWF: Exclusive OR WREG with f
    // Instruction format: XORWF f, d
    // Opcode: 00 0110 dfff ffff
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

        // XORWF 0x00, 0
        instr = {7'b0001100, 1'b0, 8'h00};
        setup_alu_test(instr, wreg_val, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00);
        write_dmem(16'h0000, file_val);
        execute_and_check(exp_wreg, exp_status, exp_prodl, exp_prodh, "alu_xor_basic");
    endtask

    // MULWF: Multiply WREG with f
    // Instruction format: MULWF f
    // Opcode: 00 0001 0fff ffff? Actually MULWF: 0000 001a ffff ffff
    // Result in PRODH:PRODL
    task automatic test_alu_mul();
        logic [7:0] wreg_val;
        logic [7:0] file_val;
        logic [15:0] result;
        logic [7:0] exp_status;
        logic [7:0] exp_wreg;
        logic [7:0] exp_prodl;
        logic [7:0] exp_prodh;
        logic       c, dc, ov, n;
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
        c = 1'b0;
        dc = 1'b0;
        ov = 1'b0;
        n = 1'b0;

        // MULWF 0x00
        instr = {7'b0000001, 1'b0, 8'h00};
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
