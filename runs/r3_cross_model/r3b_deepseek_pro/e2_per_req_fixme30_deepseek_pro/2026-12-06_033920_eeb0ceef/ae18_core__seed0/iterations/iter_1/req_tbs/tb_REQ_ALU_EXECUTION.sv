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

    // Memory models - sized for full 12-bit address space
    logic [15:0] instr_mem [0:((1<<ISIZ)-1)];
    logic [7:0]  data_mem [0:((1<<DSIZ)-1)];

    // Internal DUT state access via hierarchical paths
    wire [7:0]  rRESULT = dut.rRESULT;
    wire        rC      = dut.rC;
    wire        rZ      = dut.rZ;
    wire        rN      = dut.rN;
    wire        rOV     = dut.rOV;
    wire        rDC     = dut.rDC;
    wire [7:0]  rWREG   = dut.rWREG;
    wire [7:0]  rSTATUS = dut.rSTATUS_;
    wire [7:0]  rPRODL  = dut.rPRODL;
    wire [7:0]  rPRODH  = dut.rPRODH;

    // Clock generation
    always #5 clk_i = ~clk_i;

    //==========================================================================
    // Reset task
    //==========================================================================
    task automatic apply_reset;
        rst_i = 1'b1;
        int_i = 2'b00;
        inte_i = 2'b00;
        iwb_ack_i = 1'b0;
        dwb_ack_i = 1'b0;
        iwb_dat_i = 16'h0000;
        dwb_dat_i = 8'h00;
        repeat(5) @(posedge clk_i);
        rst_i = 1'b0;
        repeat(2) @(posedge clk_i);
    endtask

    //==========================================================================
    // Instruction memory handler
    //==========================================================================
    task automatic handle_instr_fetch;
        forever begin
            @(posedge clk_i);
            if (iwb_stb_o && !iwb_we_o) begin
                iwb_dat_i <= instr_mem[iwb_adr_o[ISIZ-1:1]];
                iwb_ack_i <= 1'b1;
                @(posedge clk_i);
                iwb_ack_i <= 1'b0;
                iwb_dat_i <= 16'h0000;
            end
        end
    endtask

    //==========================================================================
    // Data memory handler
    //==========================================================================
    task automatic handle_data_access;
        forever begin
            @(posedge clk_i);
            if (dwb_stb_o) begin
                if (dwb_we_o) begin
                    data_mem[dwb_adr_o] <= dwb_dat_o;
                    dwb_ack_i <= 1'b1;
                    @(posedge clk_i);
                    dwb_ack_i <= 1'b0;
                end else begin
                    dwb_dat_i <= data_mem[dwb_adr_o];
                    dwb_ack_i <= 1'b1;
                    @(posedge clk_i);
                    dwb_ack_i <= 1'b0;
                    dwb_dat_i <= 8'h00;
                end
            end
        end
    endtask

    //==========================================================================
    // Helper: compute ADD flags (returns packed struct)
    //==========================================================================
    function automatic logic [12:0] compute_add_flags(
        input [7:0] a, b,
        input       carry_in
    );
        logic [8:0] sum;
        logic [7:0] result;
        logic       c, z, n, ov, dc;
        sum = a + b + {8'b0, carry_in};
        result = sum[7:0];
        c = sum[8];
        z = (result == 8'h00);
        n = result[7];
        ov = (a[7] == b[7]) && (result[7] != a[7]);
        dc = (a[3:0] + b[3:0] + {3'b0, carry_in}) > 4'hF;
        // Pack: result[7:0], c, z, n, ov, dc
        compute_add_flags = {result, c, z, n, ov, dc};
    endfunction

    //==========================================================================
    // Helper: compute SUB flags (returns packed struct)
    //==========================================================================
    function automatic logic [12:0] compute_sub_flags(
        input [7:0] a, b,
        input       borrow_in
    );
        logic [8:0] diff;
        logic [7:0] result;
        logic       c, z, n, ov, dc;
        diff = a + (~b) + {8'b0, ~borrow_in};
        result = diff[7:0];
        c = diff[8];
        z = (result == 8'h00);
        n = result[7];
        ov = (a[7] != b[7]) && (result[7] != a[7]);
        dc = (a[3:0] + (~b[3:0]) + {3'b0, ~borrow_in}) > 4'hF;
        compute_sub_flags = {result, c, z, n, ov, dc};
    endfunction

    //==========================================================================
    // Helper: unpack flags from packed struct
    //==========================================================================
    function automatic void unpack_flags(
        input  logic [12:0] packed,
        output logic [7:0]  result,
        output logic        c, z, n, ov, dc
    );
        result = packed[12:5];
        c      = packed[4];
        z      = packed[3];
        n      = packed[2];
        ov     = packed[1];
        dc     = packed[0];
    endfunction

    //==========================================================================
    // Check ALU result and flags
    //==========================================================================
    task automatic check_alu_result(
        input [7:0]  expected_result,
        input        expected_c,
        input        expected_z,
        input        expected_n,
        input        expected_ov,
        input        expected_dc,
        input string test_name
    );
        if (rRESULT !== expected_result) begin
            $fatal(1, "FAIL: [REQ_ALU_EXECUTION] %s: rRESULT mismatch. Expected 0x%02h, got 0x%02h",
                   test_name, expected_result, rRESULT);
        end
        if (rC !== expected_c) begin
            $fatal(1, "FAIL: [REQ_ALU_EXECUTION] %s: Carry flag mismatch. Expected %b, got %b",
                   test_name, expected_c, rC);
        end
        if (rZ !== expected_z) begin
            $fatal(1, "FAIL: [REQ_ALU_EXECUTION] %s: Zero flag mismatch. Expected %b, got %b",
                   test_name, expected_z, rZ);
        end
        if (rN !== expected_n) begin
            $fatal(1, "FAIL: [REQ_ALU_EXECUTION] %s: Negative flag mismatch. Expected %b, got %b",
                   test_name, expected_n, rN);
        end
        if (rOV !== expected_ov) begin
            $fatal(1, "FAIL: [REQ_ALU_EXECUTION] %s: Overflow flag mismatch. Expected %b, got %b",
                   test_name, expected_ov, rOV);
        end
        if (rDC !== expected_dc) begin
            $fatal(1, "FAIL: [REQ_ALU_EXECUTION] %s: Digit Carry flag mismatch. Expected %b, got %b",
                   test_name, expected_dc, rDC);
        end
    endtask

    //==========================================================================
    // Load instruction into memory
    //==========================================================================
    task automatic load_instr(input [ISIZ-1:0] addr, input [15:0] instr);
        instr_mem[addr[ISIZ-1:1]] = instr;
    endtask

    //==========================================================================
    // Write data memory (for setup)
    //==========================================================================
    task automatic write_data_mem(input [DSIZ-1:0] addr, input [7:0] data);
        data_mem[addr] = data;
    endtask

    //==========================================================================
    // Wait for DUT to complete an instruction and return to fetch state
    // We monitor iwb_stb_o to detect new instruction fetch
    //==========================================================================
    task automatic wait_instr_complete;
        // Wait until we see a new instruction fetch (strobe on IWB)
        // First, wait for current strobe to deassert if active
        @(posedge clk_i);
        // Now wait for next strobe assertion
        while (!iwb_stb_o) @(posedge clk_i);
        // Instruction is being fetched, wait one more cycle for execution to complete
        @(posedge clk_i);
    endtask

    //==========================================================================
    // Execute a single ALU instruction and check results
    // This uses the DUT's normal instruction execution flow
    //==========================================================================
    task automatic run_alu_instr_test(
        input [15:0] instr,
        input [7:0]  init_wreg,
        input [7:0]  init_status,
        input [7:0]  file_addr,
        input [7:0]  file_data_val,
        input [7:0]  expected_result,
        input        expected_c,
        input        expected_z,
        input        expected_n,
        input        expected_ov,
        input        expected_dc,
        input string test_name
    );
        // Reset
        apply_reset();

        // Set up initial state via memory-mapped registers
        // WREG at 0xFFE8
        write_data_mem(12'hFE8, init_wreg);
        // STATUS at 0xFFD8
        write_data_mem(12'hFD8, init_status);
        // File register at specified address
        write_data_mem(file_addr, file_data_val);

        // Load instruction at address 0
        load_instr(20'h00000, instr);

        // Wait for instruction to execute
        // The DUT will fetch, decode, execute, and write back
        // We wait for a few cycles to ensure completion
        repeat(15) @(posedge clk_i);

        // Check results
        check_alu_result(expected_result, expected_c, expected_z, expected_n,
                         expected_ov, expected_dc, test_name);
    endtask

    //==========================================================================
    // PIC18 instruction encoding helpers
    //==========================================================================

    // MOVLW k: 0000 1110 kkkk kkkk
    function automatic [15:0] encode_movlw(input [7:0] k);
        encode_movlw = {8'h0E, k};
    endfunction

    // MOVWF f,a: 0110 111a ffff ffff
    function automatic [15:0] encode_movwf(input [7:0] f, input a);
        encode_movwf = {6'b011011, a, 1'b0, f};
    endfunction

    // ADDWF f,d,a: 0010 01da ffff ffff
    function automatic [15:0] encode_addwf(input [7:0] f, input d, input a);
        encode_addwf = {6'b001001, d, a, f};
    endfunction

    // ADDWFC f,d,a: 0010 00da ffff ffff
    function automatic [15:0] encode_addwfc(input [7:0] f, input d, input a);
        encode_addwfc = {6'b001000, d, a, f};
    endfunction

    // SUBWF f,d,a: 0101 11da ffff ffff
    function automatic [15:0] encode_subwf(input [7:0] f, input d, input a);
        encode_subwf = {6'b010111, d, a, f};
    endfunction

    // SUBWFB f,d,a: 0101 01da ffff ffff
    function automatic [15:0] encode_subwfb(input [7:0] f, input d, input a);
        encode_subwfb = {6'b010101, d, a, f};
    endfunction

    // ANDWF f,d,a: 0001 01da ffff ffff
    function automatic [15:0] encode_andwf(input [7:0] f, input d, input a);
        encode_andwf = {6'b000101, d, a, f};
    endfunction

    // IORWF f,d,a: 0001 00da ffff ffff
    function automatic [15:0] encode_iorwf(input [7:0] f, input d, input a);
        encode_iorwf = {6'b000100, d, a, f};
    endfunction

    // XORWF f,d,a: 0001 10da ffff ffff
    function automatic [15:0] encode_xorwf(input [7:0] f, input d, input a);
        encode_xorwf = {6'b000110, d, a, f};
    endfunction

    // NEGF f,a: 0110 110a ffff ffff
    function automatic [15:0] encode_negf(input [7:0] f, input a);
        encode_negf = {6'b011011, 1'b0, a, f};
    endfunction

    // SWAPF f,d,a: 0011 10da ffff ffff
    function automatic [15:0] encode_swapf(input [7:0] f, input d, input a);
        encode_swapf = {6'b001110, d, a, f};
    endfunction

    // RLCF f,d,a: 0011 01da ffff ffff
    function automatic [15:0] encode_rlcf(input [7:0] f, input d, input a);
        encode_rlcf = {6'b001101, d, a, f};
    endfunction

    // RRCF f,d,a: 0011 00da ffff ffff
    function automatic [15:0] encode_rrcf(input [7:0] f, input d, input a);
        encode_rrcf = {6'b001100, d, a, f};
    endfunction

    // RLNCF f,d,a: 0100 01da ffff ffff
    function automatic [15:0] encode_rlncf(input [7:0] f, input d, input a);
        encode_rlncf = {6'b010001, d, a, f};
    endfunction

    // RRNCF f,d,a: 0100 00da ffff ffff
    function automatic [15:0] encode_rrncf(input [7:0] f, input d, input a);
        encode_rrncf = {6'b010000, d, a, f};
    endfunction

    // MULWF f,a: 0000 001a ffff ffff
    function automatic [15:0] encode_mulwf(input [7:0] f, input a);
        encode_mulwf = {6'b000000, 1'b0, a, f};
    endfunction

    // CLRF f,a: 0110 101a ffff ffff
    function automatic [15:0] encode_clrf(input [7:0] f, input a);
        encode_clrf = {6'b011010, 1'b0, a, f};
    endfunction

    //==========================================================================
    // Test: Execute instruction sequence and check ALU result
    // For operations that need WREG and file register setup
    //==========================================================================
    task automatic test_alu_op_with_file(
        input [7:0]  wreg_val,
        input [7:0]  file_val,
        input [7:0]  file_addr,
        input [15:0] alu_instr,
        input [7:0]  expected_result,
        input        expected_c,
        input        expected_z,
        input        expected_n,
        input        expected_ov,
        input        expected_dc,
        input string test_name
    );
        logic [7:0] status_val;
        // STATUS register: bit7: N, bit6: OV, bit5: Z, bit4: DC, bit3: C
        // We'll set initial status to 0, but carry may need to be set for some tests
        status_val = 8'h00;

        // First, load WREG with MOVLW
        load_instr(20'h00000, encode_movlw(wreg_val));
        // Then, execute ALU instruction with destination = WREG (d=0)
        load_instr(20'h00001, alu_instr);
        // Then, MOVWF to store result (or we can check WREG directly)
        // Actually, we'll check rRESULT and flags after execution

        apply_reset();
        write_data_mem(file_addr, file_val);
        write_data_mem(12'hFD8, status_val);

        // Wait for both instructions to execute
        repeat(30) @(posedge clk_i);

        check_alu_result(expected_result, expected_c, expected_z, expected_n,
                         expected_ov, expected_dc, test_name);
    endtask

    //==========================================================================
    // Main test sequence
    //==========================================================================
    initial begin
        logic [12:0] packed_flags;
        logic [7:0]  exp_result;
        logic        exp_c, exp_z, exp_n, exp_ov, exp_dc;
        logic [7:0]  file_addr;
        logic [15:0] instr;

        // Initialize
        clk_i = 0;
        rst_i = 1;
        int_i = 2'b00;
        inte_i = 2'b00;
        iwb_ack_i = 1'b0;
        dwb_ack_i = 1'b0;
        iwb_dat_i = 16'h0000;
        dwb_dat_i = 8'h00;

        // Clear memories
        for (int i = 0; i < (1<<ISIZ); i++) instr_mem[i] = 16'h0000;
        for (int i = 0; i < (1<<DSIZ); i++) data_mem[i] = 8'h00;

        // Fork off memory interface handlers
        fork
            handle_instr_fetch();
            handle_data_access();
        join_none

        // Apply initial reset
        apply_reset();

        $display("Starting ALU tests...");

        //======================================================================
        // alu_add tests
        //======================================================================
        file_addr = 8'h20; // Use a file register address

        // Test: Simple addition 5+3=8
        packed_flags = compute_add_flags(8'h05, 8'h03, 1'b0);
        unpack_flags(packed_flags, exp_result, exp_c, exp_z, exp_n, exp_ov, exp_dc);
        instr = encode_addwf(file_addr, 1'b0, 1'b0); // d=0: store in WREG
        test_alu_op_with_file(8'h05, 8'h03, file_addr, instr,
                              exp_result, exp_c, exp_z, exp_n, exp_ov, exp_dc,
                              "alu_add_simple");

        // Test: Addition with overflow 0x40+0x40=0x80
        packed_flags = compute_add_flags(8'h40, 8'h40, 1'b0);
        unpack_flags(packed_flags, exp_result, exp_c, exp_z, exp_n, exp_ov, exp_dc);
        test_alu_op_with_file(8'h40, 8'h40, file_addr, instr,
                              exp_result, exp_c, exp_z, exp_n, exp_ov, exp_dc,
                              "alu_add_overflow");

        // Test: Addition with carry out 0xFF+0x01=0x00
        packed_flags = compute_add_flags(8'hFF, 8'h01, 1'b0);
        unpack_flags(packed_flags, exp_result, exp_c, exp_z, exp_n, exp_ov, exp_dc);
        test_alu_op_with_file(8'hFF, 8'h01, file_addr, instr,
                              exp_result, exp_c, exp_z, exp_n, exp_ov, exp_dc,
                              "alu_add_carry_out");

        // Test: add_zero_operands
        packed_flags = compute_add_flags(8'h00, 8'h00, 1'b0);
        unpack_flags(packed_flags, exp_result, exp_c, exp_z, exp_n, exp_ov, exp_dc);
        test_alu_op_with_file(8'h00, 8'h00, file_addr, instr,
                              exp_result, exp_c, exp_z, exp_n, exp_ov, exp_dc,
                              "add_zero_operands");

        // Test: add_maximum_operands 0xFF+0xFF=0xFE
        packed_flags = compute_add_flags(8'hFF, 8'hFF, 1'b0);
        unpack_flags(packed_flags, exp_result, exp_c, exp_z, exp_n, exp_ov, exp_dc);
        test_alu_op_with_file(8'hFF, 8'hFF, file_addr, instr,
                              exp_result, exp_c, exp_z, exp_n, exp_ov, exp_dc,
                              "add_maximum_operands");

        //======================================================================
        // alu_addc tests (ADDWFC)
        //======================================================================
        instr = encode_addwfc(file_addr, 1'b0, 1'b0);

        // Test with carry_in = 0
        packed_flags = compute_add_flags(8'h05, 8'h03, 1'b0);
        unpack_flags(packed_flags, exp_result, exp_c, exp_z, exp_n, exp_ov, exp_dc);
        test_alu_op_with_file(8'h05, 8'h03, file_addr, instr,
                              exp_result, exp_c, exp_z, exp_n, exp_ov, exp_dc,
                              "alu_addc_carry0");

        // Test with carry_in = 1: need to set STATUS.C=1 before instruction
        // We'll use a separate approach: set STATUS via memory-mapped write
        begin
            apply_reset();
            write_data_mem(file_addr, 8'h03);
            write_data_mem(12'hFD8, 8'h08); // STATUS with C=1 (bit3)
            load_instr(20'h00000, encode_movlw(8'h05));
            load_instr(20'h00001, instr);
            repeat(30) @(posedge clk_i);
            packed_flags = compute_add_flags(8'h05, 8'h03, 1'b1);
            unpack_flags(packed_flags, exp_result, exp_c, exp_z, exp_n, exp_ov, exp_dc);
            check_alu_result(exp_result, exp_c, exp_z, exp_n, exp_ov, exp_dc,
                             "alu_addc_carry1");
        end

        //======================================================================
        // alu_sub tests
        //======================================================================
        instr = encode_subwf(file_addr, 1'b0, 1'b0);

        // Test: Simple subtraction 0x0A-0x03=0x07
        packed_flags = compute_sub_flags(8'h0A, 8'h03, 1'b0);
        unpack_flags(packed_flags, exp_result, exp_c, exp_z, exp_n, exp_ov, exp_dc);
        test_alu_op_with_file(8'h0A, 8'h03, file_addr, instr,
                              exp_result, exp_c, exp_z, exp_n, exp_ov, exp_dc,
                              "alu_sub_simple");

        // Test: subtract_equal_operands 0x55-0x55=0x00
        packed_flags = compute_sub_flags(8'h55, 8'h55, 1'b0);
        unpack_flags(packed_flags, exp_result, exp_c, exp_z, exp_n, exp_ov, exp_dc);
        test_alu_op_with_file(8'h55, 8'h55, file_addr, instr,
                              exp_result, exp_c, exp_z, exp_n, exp_ov, exp_dc,
                              "subtract_equal_operands");

        // Test: subtract_smaller_target 0x03-0x0A=0xF9 (negative)
        packed_flags = compute_sub_flags(8'h03, 8'h0A, 1'b0);
        unpack_flags(packed_flags, exp_result, exp_c, exp_z, exp_n, exp_ov, exp_dc);
        test_alu_op_with_file(8'h03, 8'h0A, file_addr, instr,
                              exp_result, exp_c, exp_z, exp_n, exp_ov, exp_dc,
                              "subtract_smaller_target");

        //======================================================================
        // alu_subc tests (SUBWFB)
        //======================================================================
        instr = encode_subwfb(file_addr, 1'b0, 1'b0);

        // Test with borrow_in = 0
        packed_flags = compute_sub_flags(8'h0A, 8'h03, 1'b0);
        unpack_flags(packed_flags, exp_result, exp_c, exp_z, exp_n, exp_ov, exp_dc);
        test_alu_op_with_file(8'h0A, 8'h03, file_addr, instr,
                              exp_result, exp_c, exp_z, exp_n, exp_ov, exp_dc,
                              "alu_subc_borrow0");

        // Test with borrow_in = 1 (STATUS.C=0 means borrow)
        begin
            apply_reset();
            write_data_mem(file_addr, 8'h03);
            write_data_mem(12'hFD8, 8'h00); // STATUS with C=0 (borrow)
            load_instr(20'h00000, encode_movlw(8'h0A));
            load_instr(20'h00001, instr);
            repeat(30) @(posedge clk_i);
            packed_flags = compute_sub_flags(8'h0A, 8'h03, 1'b1);
            unpack_flags(packed_flags, exp_result, exp_c, exp_z, exp_n, exp_ov, exp_dc);
            check_alu_result(exp_result, exp_c, exp_z, exp_n, exp_ov, exp_dc,
                             "alu_subc_borrow1");
        end

        //======================================================================
        // alu_neg tests (NEGF)
        //======================================================================
        instr = encode_negf(file_addr, 1'b0);

        // NEG of 0x05: result = 0xFB, C=0 (borrow), Z=0, N=1, OV=0, DC=0
        test_alu_op_with_file(8'h00, 8'h05, file_addr, instr,
                              8'hFB, 1'b0, 1'b0, 1'b1, 1'b0, 1'b0,
                              "alu_neg_positive");

        // NEG of 0x00: result = 0x00, C=1, Z=1, N=0, OV=0, DC=1
        test_alu_op_with_file(8'h00, 8'h00, file_addr, instr,
                              8'h00, 1'b1, 1'b1, 1'b0, 1'b0, 1'b1,
                              "alu_neg_zero");

        // NEG of 0x80: result = 0x80, C=0, Z=0, N=1, OV=1, DC=0
        test_alu_op_with_file(8'h00, 8'h80, file_addr, instr,
                              8'h80, 1'b0, 1'b0, 1'b1, 1'b1, 1'b0,
                              "alu_neg_overflow");

        //======================================================================
        // alu_and tests
        //======================================================================
        instr = encode_andwf(file_addr, 1'b0, 1'b0);

        // AND 0xFF & 0x0F = 0x0F
        test_alu_op_with_file(8'hFF, 8'h0F, file_addr, instr,
                              8'h0F, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0,
                              "alu_and");

        // AND 0xF0 & 0x0F = 0x00 (zero)
        test_alu_op_with_file(8'hF0, 8'h0F, file_addr, instr,
                              8'h00, 1'b0, 1'b1, 1'b0, 1'b0, 1'b0,
                              "alu_and_zero");

        //======================================================================
        // alu_ior tests
        //======================================================================
        instr = encode_iorwf(file_addr, 1'b0, 1'b0);

        // IOR 0xF0 | 0x0F = 0xFF
        test_alu_op_with_file(8'hF0, 8'h0F, file_addr, instr,
                              8'hFF, 1'b0, 1'b0, 1'b1, 1'b0, 1'b0,
                              "alu_ior");

        //======================================================================
        // alu_xor tests
        //======================================================================
        instr = encode_xorwf(file_addr, 1'b0, 1'b0);

        // XOR 0xFF ^ 0x0F = 0xF0
        test_alu_op_with_file(8'hFF, 8'h0F, file_addr, instr,
                              8'hF0, 1'b0, 1'b0, 1'b1, 1'b0, 1'b0,
                              "alu_xor");

        // XOR 0xAA ^ 0xAA = 0x00 (zero)
        test_alu_op_with_file(8'hAA, 8'hAA, file_addr, instr,
                              8'h00, 1'b0, 1'b1, 1'b0, 1'b0, 1'b0,
                              "alu_xor_zero");

        //======================================================================
        // alu_swap tests
        //======================================================================
        instr = encode_swapf(file_addr, 1'b0, 1'b0);

        // SWAP 0xA5 -> 0x5A
        test_alu_op_with_file(8'h00, 8'hA5, file_addr, instr,
                              8'h5A, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0,
                              "alu_swap");

        // SWAP 0x00 -> 0x00 (zero)
        test_alu_op_with_file(8'h00, 8'h00, file_addr, instr,
                              8'h00, 1'b0, 1'b1, 1'b0, 1'b0, 1'b0,
                              "alu_swap_zero");

        //======================================================================
        // alu_rrc tests (RRCF)
        //======================================================================
        instr = encode_rrcf(file_addr, 1'b0, 1'b0);

        // RRC with C=0: 0x01 -> 0x00, C=1
        test_alu_op_with_file(8'h00, 8'h01, file_addr, instr,
                              8'h00, 1'b1, 1'b1, 1'b0, 1'b0, 1'b0,
                              "alu_rrc_carry0");

        // RRC with C=1: need STATUS.C=1
        begin
            apply_reset();
            write_data_mem(file_addr, 8'h00);
            write_data_mem(12'hFD8, 8'h08); // C=1
            load_instr(20'h00000, instr);
            repeat(30) @(posedge clk_i);
            // RRC: result = {C, data[7:1]} = {1, 0x00[7:1]} = 0x80, new C = data[0] = 0
            check_alu_result(8'h80, 1'b0, 1'b0, 1'b1, 1'b0, 1'b0, "alu_rrc_carry1");
        end

        //======================================================================
        // alu_rlc tests (RLCF)
        //======================================================================
        instr = encode_rlcf(file_addr, 1'b0, 1'b0);

        // RLC with C=0: 0x80 -> 0x00, C=1
        test_alu_op_with_file(8'h00, 8'h80, file_addr, instr,
                              8'h00, 1'b1, 1'b1, 1'b0, 1'b0, 1'b0,
                              "alu_rlc_carry0");

        // RLC with C=1
        begin
            apply_reset();
            write_data_mem(file_addr, 8'h00);
            write_data_mem(12'hFD8, 8'h08); // C=1
            load_instr(20'h00000, instr);
            repeat(30) @(posedge clk_i);
            // RLC: result = {data[6:0], C} = {0x00[6:0], 1} = 0x01, new C = data[7] = 0
            check_alu_result(8'h01, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, "alu_rlc_carry1");
        end

        //======================================================================
        // alu_rrnc tests (RRNCF)
        //======================================================================
        instr = encode_rrncf(file_addr, 1'b0, 1'b0);

        // RRNC: 0x01 -> 0x80, C=1 (bit0 shifted to carry)
        test_alu_op_with_file(8'h00, 8'h01, file_addr, instr,
                              8'h80, 1'b1, 1'b0, 1'b1, 1'b0, 1'b0,
                              "alu_rrnc");

        //======================================================================
        // alu_rlnc tests (RLNCF)
        //======================================================================
        instr = encode_rlncf(file_addr, 1'b0, 1'b0);

        // RLNC: 0x80 -> 0x01, C=1 (bit7 shifted to carry)
        test_alu_op_with_file(8'h00, 8'h80, file_addr, instr,
                              8'h01, 1'b1, 1'b0, 1'b0, 1'b0, 1'b0,
                              "alu_rlnc");

        //======================================================================
        // alu_mul tests (MULWF)
        //======================================================================
        // MULWF stores result in PRODH:PRODL, not rRESULT
        // We need to check PRODH and PRODL after multiply
        begin
            apply_reset();
            write_data_mem(8'h20, 8'h03); // File register = 3
            load_instr(20'h00000, encode_movlw(8'h05)); // WREG = 5
            load_instr(20'h00001, encode_mulwf(8'h20, 1'b0)); // MULWF 0x20
            repeat(30) @(posedge clk_i);

            // Check PRODH:PRODL = 0x000F
            if (rPRODH !== 8'h00) begin
                $fatal(1, "FAIL: [REQ_ALU_EXECUTION] alu_mul_simple: PRODH mismatch. Expected 0x00, got 0x%02h", rPRODH);
            end
            if (rPRODL !== 8'h0F) begin
                $fatal(1, "FAIL: [REQ_ALU_EXECUTION] alu_mul_simple: PRODL mismatch. Expected 0x0F, got 0x%02h", rPRODL);
            end
        end

        // Multiply with zero
        begin
            apply_reset();
            write_data_mem(8'h20, 8'hFF);
            load_instr(20'h00000, encode_movlw(8'h00));
            load_instr(20'h00001, encode_mulwf(8'h20, 1'b0));
            repeat(30) @(posedge clk_i);

            if (rPRODH !== 8'h00) begin
                $fatal(1, "FAIL: [REQ_ALU_EXECUTION] alu_mul_zero: PRODH mismatch. Expected 0x00, got 0x%02h", rPRODH);
            end
            if (rPRODL !== 8'h00) begin
                $fatal(1, "FAIL: [REQ_ALU_EXECUTION] alu_mul_zero: PRODL mismatch. Expected 0x00, got 0x%02h", rPRODL);
            end
        end

        // Multiply max values: 255 * 255 = 65025 = 0xFE01
        begin
            apply_reset();
            write_data_mem(8'h20, 8'hFF);
            load_instr(20'h00000, encode_movlw(8'hFF));
            load_instr(20'h00001, encode_mulwf(8'h20, 1'b0));
            repeat(30) @(posedge clk_i);

            if (rPRODH !== 8'hFE) begin
                $fatal(1, "FAIL: [REQ_ALU_EXECUTION] alu_mul_max: PRODH mismatch. Expected 0xFE, got 0x%02h", rPRODH);
            end
            if (rPRODL !== 8'h01) begin
                $fatal(1, "FAIL: [REQ_ALU_EXECUTION] alu_mul_max: PRODL mismatch. Expected 0x01, got 0x%02h", rPRODL);
            end
        end

        $display("PASS: [REQ_ALU_EXECUTION]");
        $finish;
    end

endmodule
