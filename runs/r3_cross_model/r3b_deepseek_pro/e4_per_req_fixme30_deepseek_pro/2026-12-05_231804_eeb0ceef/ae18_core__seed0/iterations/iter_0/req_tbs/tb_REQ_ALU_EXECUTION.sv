// Testbench for REQ_ALU_EXECUTION
// Verifies arithmetic and logical operations of ae18_core
// Uses Wishbone bus functional model to drive instructions and check results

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

    // Memory models
    logic [15:0] instr_mem [0:1023];
    logic [7:0]  data_mem [0:4095];

    // Test control
    integer test_num;
    integer cycle_count;
    integer timeout;

    // Expected results tracking
    logic [7:0] expected_wreg;
    logic [7:0] expected_status;
    logic expected_c;
    logic expected_z;
    logic expected_n;
    logic expected_ov;
    logic expected_dc;

    // Clock generation
    initial begin
        clk_i = 1'b0;
        forever #5 clk_i = ~clk_i;
    end

    // Reset initialization
    task automatic do_reset();
        rst_i = 1'b1;
        int_i = 2'b00;
        inte_i = 2'b00;
        iwb_dat_i = 16'h0000;
        iwb_ack_i = 1'b0;
        dwb_dat_i = 8'h00;
        dwb_ack_i = 1'b0;
        repeat(10) @(posedge clk_i);
        rst_i = 1'b0;
        repeat(5) @(posedge clk_i);
    endtask

    // Initialize memory
    task automatic init_memory();
        integer i;
        for (i = 0; i < 1024; i++) begin
            instr_mem[i] = 16'h0000;
        end
        for (i = 0; i < 4096; i++) begin
            data_mem[i] = 8'h00;
        end
    endtask

    // Wishbone instruction bus responder
    task automatic iwb_responder();
        forever begin
            @(posedge clk_i);
            if (iwb_stb_o && !iwb_ack_i) begin
                // Respond with instruction from memory
                iwb_dat_i <= instr_mem[iwb_adr_o[ISIZ-1:1]];
                iwb_ack_i <= 1'b1;
                @(posedge clk_i);
                iwb_ack_i <= 1'b0;
            end
        end
    endtask

    // Wishbone data bus responder
    task automatic dwb_responder();
        forever begin
            @(posedge clk_i);
            if (dwb_stb_o && !dwb_ack_i) begin
                if (dwb_we_o) begin
                    // Write to data memory
                    data_mem[dwb_adr_o] <= dwb_dat_o;
                end else begin
                    // Read from data memory
                    dwb_dat_i <= data_mem[dwb_adr_o];
                end
                dwb_ack_i <= 1'b1;
                @(posedge clk_i);
                dwb_ack_i <= 1'b0;
            end
        end
    endtask

    // Load instruction into memory
    task automatic load_instruction(input [19:0] addr, input [15:0] instr);
        instr_mem[addr[19:1]] = instr;
    endtask

    // Load data into memory
    task automatic load_data(input [11:0] addr, input [7:0] data);
        data_mem[addr] = data;
    endtask

    // Read data from memory
    task automatic read_data(input [11:0] addr, output [7:0] data);
        data = data_mem[addr];
    endtask

    // Wait for specific number of cycles
    task automatic wait_cycles(input integer n);
        repeat(n) @(posedge clk_i);
    endtask

    // Run core and wait for completion
    task automatic run_core(input integer max_cycles);
        cycle_count = 0;
        timeout = 0;
        while (cycle_count < max_cycles && !timeout) begin
            @(posedge clk_i);
            cycle_count = cycle_count + 1;
        end
        if (cycle_count >= max_cycles) begin
            $display("Warning: Timeout after %0d cycles", max_cycles);
        end
    endtask

    // Check WREG value via memory-mapped read
    task automatic check_wreg(input [7:0] expected, input string op_name);
        logic [7:0] actual;
        // WREG is at address 0xFFE8 in data memory space
        // We need to read it through a data memory access
        // Since we can't directly read internal registers, we'll use
        // a sequence that stores WREG to a known memory location
        // For now, we'll check via the data memory model
        actual = data_mem[12'hFE8]; // aWREG = 16'hFFE8, lower 12 bits
        if (actual !== expected) begin
            $fatal(1, "FAIL: [REQ_ALU_EXECUTION] %s: WREG mismatch. Expected 0x%02h, got 0x%02h",
                   op_name, expected, actual);
        end
    endtask

    // Check STATUS register
    task automatic check_status(input [7:0] expected, input string op_name);
        logic [7:0] actual;
        actual = data_mem[12'hFD8]; // aSTATUS = 16'hFFD8
        if (actual !== expected) begin
            $fatal(1, "FAIL: [REQ_ALU_EXECUTION] %s: STATUS mismatch. Expected 0x%02h, got 0x%02h",
                   op_name, expected, actual);
        end
    endtask

    // Check specific flag in STATUS
    task automatic check_carry(input logic expected, input string op_name);
        logic [7:0] status_val;
        status_val = data_mem[12'hFD8];
        if (status_val[0] !== expected) begin
            $fatal(1, "FAIL: [REQ_ALU_EXECUTION] %s: Carry flag mismatch. Expected %b, got %b",
                   op_name, expected, status_val[0]);
        end
    endtask

    task automatic check_zero(input logic expected, input string op_name);
        logic [7:0] status_val;
        status_val = data_mem[12'hFD8];
        if (status_val[2] !== expected) begin
            $fatal(1, "FAIL: [REQ_ALU_EXECUTION] %s: Zero flag mismatch. Expected %b, got %b",
                   op_name, expected, status_val[2]);
        end
    endtask

    task automatic check_negative(input logic expected, input string op_name);
        logic [7:0] status_val;
        status_val = data_mem[12'hFD8];
        if (status_val[4] !== expected) begin
            $fatal(1, "FAIL: [REQ_ALU_EXECUTION] %s: Negative flag mismatch. Expected %b, got %b",
                   op_name, expected, status_val[4]);
        end
    endtask

    task automatic check_overflow(input logic expected, input string op_name);
        logic [7:0] status_val;
        status_val = data_mem[12'hFD8];
        if (status_val[3] !== expected) begin
            $fatal(1, "FAIL: [REQ_ALU_EXECUTION] %s: Overflow flag mismatch. Expected %b, got %b",
                   op_name, expected, status_val[3]);
        end
    endtask

    task automatic check_digit_carry(input logic expected, input string op_name);
        logic [7:0] status_val;
        status_val = data_mem[12'hFD8];
        if (status_val[1] !== expected) begin
            $fatal(1, "FAIL: [REQ_ALU_EXECUTION] %s: Digit carry flag mismatch. Expected %b, got %b",
                   op_name, expected, status_val[1]);
        end
    endtask

    // ============================================================
    // ALU Operation Test Sequences
    // Each test loads appropriate instructions and data, runs core,
    // and checks results
    // ============================================================

    // Helper: Build a simple program that performs an ALU operation
    // and stores result to a known memory location
    // Instruction encoding based on PIC18-like architecture:
    // We'll use MOVLW to load literal to WREG
    // MOVWF to store WREG to memory
    // ADDLW, SUBLW, ANDLW, IORLW, XORLW, MULLW for ALU ops with literal
    // We'll also need to set up proper program flow

    // MOVLW k: 0000 1110 kkkk kkkk (0x0Ekk)
    // ADDLW k: 0000 1111 kkkk kkkk (0x0Fkk)
    // SUBLW k: 0000 0010 kkkk kkkk (0x02kk) - Note: SUBLW does k - WREG
    // ANDLW k: 0000 1011 kkkk kkkk (0x0Bkk)
    // IORLW k: 0000 1001 kkkk kkkk (0x09kk)
    // XORLW k: 0000 1010 kkkk kkkk (0x0Akk)
    // MULLW k: 0000 1101 kkkk kkkk (0x0Dkk)
    // MOVWF f: 0110 111a ffff ffff (0x6EFF for a=0, or 0x6FFF for a=1)
    // NEGF f: 0110 110a ffff ffff (0x6CFF for a=0)
    // SWAPF f: 0011 10da ffff ffff
    // RLCF f: 0011 01da ffff ffff
    // RRCF f: 0011 00da ffff ffff
    // RLNCF f: 0100 01da ffff ffff
    // RRNCF f: 0100 00da ffff ffff
    // ADDWF f: 0010 01da ffff ffff
    // ADDWFC f: 0010 00da ffff ffff
    // SUBWF f: 0101 11da ffff ffff
    // SUBWFB f: 0101 10da ffff ffff
    // ANDWF f: 0001 01da ffff ffff
    // IORWF f: 0001 00da ffff ffff
    // XORWF f: 0001 10da ffff ffff
    // MULWF f: 0000 001a ffff ffff
    // CLRF f: 0110 101a ffff ffff
    // GOTO k: 1110 1111 kkkk kkkk (2-word)
    // BSF f,b: 1000 bbba ffff ffff
    // BCF f,b: 1001 bbba ffff ffff

    // Memory map for test data:
    // 0x000: Test operand storage
    // 0x001: Result storage
    // 0x002: Temporary storage

    task automatic test_alu_add();
        integer i;
        logic [7:0] op1, op2, expected_result;
        logic [7:0] expected_status_val;
        logic expected_c_bit, expected_z_bit, expected_n_bit;
        logic expected_ov_bit, expected_dc_bit;
        logic [15:0] sum_9bit;

        $display("Test: ALU ADD");
        test_num = 1;

        // Test various operand combinations
        for (i = 0; i < 10; i++) begin
            case (i)
                0: begin op1 = 8'h00; op2 = 8'h00; end
                1: begin op1 = 8'h01; op2 = 8'h01; end
                2: begin op1 = 8'hFF; op2 = 8'h01; end
                3: begin op1 = 8'h7F; op2 = 8'h01; end
                4: begin op1 = 8'h80; op2 = 8'h80; end
                5: begin op1 = 8'h55; op2 = 8'hAA; end
                6: begin op1 = 8'h0F; op2 = 8'h01; end
                7: begin op1 = 8'hFF; op2 = 8'hFF; end
                8: begin op1 = 8'h12; op2 = 8'h34; end
                9: begin op1 = 8'hAB; op2 = 8'hCD; end
            endcase

            // Calculate expected results
            sum_9bit = {1'b0, op1} + {1'b0, op2};
            expected_result = sum_9bit[7:0];
            expected_c_bit = sum_9bit[8];
            expected_dc_bit = (op1[3:0] + op2[3:0]) > 4'hF;
            expected_z_bit = (expected_result == 8'h00);
            expected_n_bit = expected_result[7];
            expected_ov_bit = ((op1[7] == op2[7]) && (expected_result[7] != op1[7]));

            // Build program:
            // MOVLW op1
            // MOVWF 0x000  (store op1)
            // MOVLW op2
            // ADDWF 0x000, W  (WREG = op1 + op2)
            // MOVWF 0x001  (store result)
            // GOTO $ (infinite loop)

            init_memory();
            load_instruction(20'h00000, {8'h0E, op1});        // MOVLW op1
            load_instruction(20'h00002, 16'h6E00);             // MOVWF 0x000
            load_instruction(20'h00004, {8'h0E, op2});        // MOVLW op2
            load_instruction(20'h00006, 16'h2400);             // ADDWF 0x000, W
            load_instruction(20'h00008, 16'h6E01);             // MOVWF 0x001
            load_instruction(20'h0000A, 16'hEF00);             // GOTO 0x000 (first word)
            load_instruction(20'h0000C, 16'hF000);             // GOTO 0x000 (second word)

            do_reset();
            run_core(50);

            // Check result
            check_wreg(expected_result, $sformatf("ADD 0x%02h+0x%02h", op1, op2));
            // Check flags
            expected_status_val = {3'b000, expected_n_bit, expected_ov_bit, expected_z_bit, expected_dc_bit, expected_c_bit};
            check_status(expected_status_val, $sformatf("ADD flags 0x%02h+0x%02h", op1, op2));
        end
    endtask

    task automatic test_alu_addc();
        logic [7:0] op1, op2, expected_result;
        logic [7:0] expected_status_val;
        logic expected_c_bit, expected_z_bit, expected_n_bit;
        logic expected_ov_bit, expected_dc_bit;
        logic [15:0] sum_9bit;
        logic carry_in;

        $display("Test: ALU ADDC (Add with Carry)");

        // Test with carry = 0
        carry_in = 1'b0;
        op1 = 8'h55;
        op2 = 8'hAA;
        sum_9bit = {1'b0, op1} + {1'b0, op2} + {8'h00, carry_in};
        expected_result = sum_9bit[7:0];
        expected_c_bit = sum_9bit[8];
        expected_dc_bit = (op1[3:0] + op2[3:0] + {3'b0, carry_in}) > 4'hF;
        expected_z_bit = (expected_result == 8'h00);
        expected_n_bit = expected_result[7];
        expected_ov_bit = ((op1[7] == op2[7]) && (expected_result[7] != op1[7]));

        // Build program with carry cleared first
        init_memory();
        // BCF STATUS, 0  (clear carry)
        load_instruction(20'h00000, 16'h9FD8);  // BCF 0xFD8, 0 (STATUS, C)
        // MOVLW op1
        load_instruction(20'h00002, {8'h0E, op1});
        // MOVWF 0x000
        load_instruction(20'h00004, 16'h6E00);
        // MOVLW op2
        load_instruction(20'h00006, {8'h0E, op2});
        // ADDWFC 0x000, W
        load_instruction(20'h00008, 16'h2000);
        // MOVWF 0x001
        load_instruction(20'h0000A, 16'h6E01);
        // GOTO $
        load_instruction(20'h0000C, 16'hEF00);
        load_instruction(20'h0000E, 16'hF000);

        do_reset();
        run_core(50);

        check_wreg(expected_result, $sformatf("ADDC carry=0: 0x%02h+0x%02h", op1, op2));
        expected_status_val = {3'b000, expected_n_bit, expected_ov_bit, expected_z_bit, expected_dc_bit, expected_c_bit};
        check_status(expected_status_val, $sformatf("ADDC flags carry=0: 0x%02h+0x%02h", op1, op2));

        // Test with carry = 1
        carry_in = 1'b1;
        op1 = 8'h01;
        op2 = 8'h01;
        sum_9bit = {1'b0, op1} + {1'b0, op2} + {8'h00, carry_in};
        expected_result = sum_9bit[7:0];
        expected_c_bit = sum_9bit[8];
        expected_dc_bit = (op1[3:0] + op2[3:0] + {3'b0, carry_in}) > 4'hF;
        expected_z_bit = (expected_result == 8'h00);
        expected_n_bit = expected_result[7];
        expected_ov_bit = ((op1[7] == op2[7]) && (expected_result[7] != op1[7]));

        init_memory();
        // BSF STATUS, 0  (set carry)
        load_instruction(20'h00000, 16'h8FD8);  // BSF 0xFD8, 0
        // MOVLW op1
        load_instruction(20'h00002, {8'h0E, op1});
        // MOVWF 0x000
        load_instruction(20'h00004, 16'h6E00);
        // MOVLW op2
        load_instruction(20'h00006, {8'h0E, op2});
        // ADDWFC 0x000, W
        load_instruction(20'h00008, 16'h2000);
        // MOVWF 0x001
        load_instruction(20'h0000A, 16'h6E01);
        // GOTO $
        load_instruction(20'h0000C, 16'hEF00);
        load_instruction(20'h0000E, 16'hF000);

        do_reset();
        run_core(50);

        check_wreg(expected_result, $sformatf("ADDC carry=1: 0x%02h+0x%02h", op1, op2));
        expected_status_val = {3'b000, expected_n_bit, expected_ov_bit, expected_z_bit, expected_dc_bit, expected_c_bit};
        check_status(expected_status_val, $sformatf("ADDC flags carry=1: 0x%02h+0x%02h", op1, op2));
    endtask

    task automatic test_alu_sub();
        logic [7:0] op1, op2, expected_result;
        logic [7:0] expected_status_val;
        logic expected_c_bit, expected_z_bit, expected_n_bit;
        logic expected_ov_bit, expected_dc_bit;
        logic [15:0] diff_9bit;
        integer i;

        $display("Test: ALU SUB");

        for (i = 0; i < 10; i++) begin
            case (i)
                0: begin op1 = 8'h00; op2 = 8'h00; end
                1: begin op1 = 8'h02; op2 = 8'h01; end
                2: begin op1 = 8'h01; op2 = 8'h02; end
                3: begin op1 = 8'hFF; op2 = 8'hFE; end
                4: begin op1 = 8'h80; op2 = 8'h01; end
                5: begin op1 = 8'h7F; op2 = 8'hFF; end
                6: begin op1 = 8'h55; op2 = 8'hAA; end
                7: begin op1 = 8'h00; op2 = 8'h01; end
                8: begin op1 = 8'h12; op2 = 8'h34; end
                9: begin op1 = 8'hAB; op2 = 8'hCD; end
            endcase

            // SUBWF f, W: WREG = f - WREG
            // So we load op2 into WREG, op1 into memory, then SUBWF
            diff_9bit = {1'b0, op1} - {1'b0, op2};
            expected_result = diff_9bit[7:0];
            expected_c_bit = ~diff_9bit[8];  // Borrow is inverse of carry
            expected_dc_bit = (op1[3:0] >= op2[3:0]);
            expected_z_bit = (expected_result == 8'h00);
            expected_n_bit = expected_result[7];
            expected_ov_bit = ((op1[7] != op2[7]) && (expected_result[7] != op1[7]));

            init_memory();
            // MOVLW op1
            load_instruction(20'h00000, {8'h0E, op1});
            // MOVWF 0x000
            load_instruction(20'h00002, 16'h6E00);
            // MOVLW op2
            load_instruction(20'h00004, {8'h0E, op2});
            // SUBWF 0x000, W
            load_instruction(20'h00006, 16'h5C00);
            // MOVWF 0x001
            load_instruction(20'h00008, 16'h6E01);
            // GOTO $
            load_instruction(20'h0000A, 16'hEF00);
            load_instruction(20'h0000C, 16'hF000);

            do_reset();
            run_core(50);

            check_wreg(expected_result, $sformatf("SUB 0x%02h-0x%02h", op1, op2));
            expected_status_val = {3'b000, expected_n_bit, expected_ov_bit, expected_z_bit, expected_dc_bit, expected_c_bit};
            check_status(expected_status_val, $sformatf("SUB flags 0x%02h-0x%02h", op1, op2));
        end
    endtask

    task automatic test_alu_subc();
        logic [7:0] op1, op2, expected_result;
        logic [7:0] expected_status_val;
        logic expected_c_bit, expected_z_bit, expected_n_bit;
        logic expected_ov_bit, expected_dc_bit;
        logic [15:0] diff_9bit;
        logic borrow_in;

        $display("Test: ALU SUBC (Subtract with Borrow)");

        // Test with borrow = 0 (carry = 1)
        borrow_in = 1'b0;
        op1 = 8'h05;
        op2 = 8'h02;
        diff_9bit = {1'b0, op1} - {1'b0, op2} - {8'h00, borrow_in};
        expected_result = diff_9bit[7:0];
        expected_c_bit = ~diff_9bit[8];
        expected_dc_bit = (op1[3:0] >= (op2[3:0] + borrow_in));
        expected_z_bit = (expected_result == 8'h00);
        expected_n_bit = expected_result[7];
        expected_ov_bit = ((op1[7] != op2[7]) && (expected_result[7] != op1[7]));

        init_memory();
        // BSF STATUS, 0  (set carry = 1, borrow = 0)
        load_instruction(20'h00000, 16'h8FD8);
        // MOVLW op1
        load_instruction(20'h00002, {8'h0E, op1});
        // MOVWF 0x000
        load_instruction(20'h00004, 16'h6E00);
        // MOVLW op2
        load_instruction(20'h00006, {8'h0E, op2});
        // SUBWFB 0x000, W
        load_instruction(20'h00008, 16'h5800);
        // MOVWF 0x001
        load_instruction(20'h0000A, 16'h6E01);
        // GOTO $
        load_instruction(20'h0000C, 16'hEF00);
        load_instruction(20'h0000E, 16'hF000);

        do_reset();
        run_core(50);

        check_wreg(expected_result, $sformatf("SUBC borrow=0: 0x%02h-0x%02h", op1, op2));
        expected_status_val = {3'b000, expected_n_bit, expected_ov_bit, expected_z_bit, expected_dc_bit, expected_c_bit};
        check_status(expected_status_val, $sformatf("SUBC flags borrow=0: 0x%02h-0x%02h", op1, op2));

        // Test with borrow = 1 (carry = 0)
        borrow_in = 1'b1;
        op1 = 8'h05;
        op2 = 8'h02;
        diff_9bit = {1'b0, op1} - {1'b0, op2} - {8'h00, borrow_in};
        expected_result = diff_9bit[7:0];
        expected_c_bit = ~diff_9bit[8];
        expected_dc_bit = (op1[3:0] >= (op2[3:0] + borrow_in));
        expected_z_bit = (expected_result == 8'h00);
        expected_n_bit = expected_result[7];
        expected_ov_bit = ((op1[7] != op2[7]) && (expected_result[7] != op1[7]));

        init_memory();
        // BCF STATUS, 0  (clear carry = 0, borrow = 1)
        load_instruction(20'h00000, 16'h9FD8);
        // MOVLW op1
        load_instruction(20'h00002, {8'h0E, op1});
        // MOVWF 0x000
        load_instruction(20'h00004, 16'h6E00);
        // MOVLW op2
        load_instruction(20'h00006, {8'h0E, op2});
        // SUBWFB 0x000, W
        load_instruction(20'h00008, 16'h5800);
        // MOVWF 0x001
        load_instruction(20'h0000A, 16'h6E01);
        // GOTO $
        load_instruction(20'h0000C, 16'hEF00);
        load_instruction(20'h0000E, 16'hF000);

        do_reset();
        run_core(50);

        check_wreg(expected_result, $sformatf("SUBC borrow=1: 0x%02h-0x%02h", op1, op2));
        expected_status_val = {3'b000, expected_n_bit, expected_ov_bit, expected_z_bit, expected_dc_bit, expected_c_bit};
        check_status(expected_status_val, $sformatf("SUBC flags borrow=1: 0x%02h-0x%02h", op1, op2));
    endtask

    task automatic test_alu_neg();
        logic [7:0] op, expected_result;
        logic [7:0] expected_status_val;
        logic expected_c_bit, expected_z_bit, expected_n_bit;
        logic expected_ov_bit;
        integer i;

        $display("Test: ALU NEG (Negate)");

        for (i = 0; i < 8; i++) begin
            case (i)
                0: op = 8'h00;
                1: op = 8'h01;
                2: op = 8'hFF;
                3: op = 8'h80;
                4: op = 8'h7F;
                5: op = 8'h55;
                6: op = 8'hAA;
                7: op = 8'h12;
            endcase

            expected_result = (~op) + 8'h01;
            expected_c_bit = (op != 8'h00);
            expected_z_bit = (expected_result == 8'h00);
            expected_n_bit = expected_result[7];
            expected_ov_bit = (op == 8'h80);

            init_memory();
            // MOVLW op
            load_instruction(20'h00000, {8'h0E, op});
            // MOVWF 0x000
            load_instruction(20'h00002, 16'h6E00);
            // NEGF 0x000, W
            load_instruction(20'h00004, 16'h6C00);
            // MOVWF 0x001
            load_instruction(20'h00006, 16'h6E01);
            // GOTO $
            load_instruction(20'h00008, 16'hEF00);
            load_instruction(20'h0000A, 16'hF000);

            do_reset();
            run_core(50);

            check_wreg(expected_result, $sformatf("NEG 0x%02h", op));
            expected_status_val = {3'b000, expected_n_bit, expected_ov_bit, expected_z_bit, 1'b0, expected_c_bit};
            check_status(expected_status_val, $sformatf("NEG flags 0x%02h", op));
        end
    endtask

    task automatic test_alu_rrc();
        logic [7:0] op, expected_result;
        logic expected_c_bit, expected_z_bit, expected_n_bit;
        logic carry_in;
        integer i;

        $display("Test: ALU RRC (Rotate Right through Carry)");

        for (i = 0; i < 6; i++) begin
            case (i)
                0: begin op = 8'h55; carry_in = 1'b0; end
                1: begin op = 8'hAA; carry_in = 1'b0; end
                2: begin op = 8'h01; carry_in = 1'b0; end
                3: begin op = 8'h80; carry_in = 1'b0; end
                4: begin op = 8'h55; carry_in = 1'b1; end
                5: begin op = 8'h00; carry_in = 1'b1; end
            endcase

            expected_result = {carry_in, op[7:1]};
            expected_c_bit = op[0];
            expected_z_bit = (expected_result == 8'h00);
            expected_n_bit = expected_result[7];

            init_memory();
            if (carry_in)
                load_instruction(20'h00000, 16'h8FD8);  // BSF STATUS, 0
            else
                load_instruction(20'h00000, 16'h9FD8);  // BCF STATUS, 0
            // MOVLW op
            load_instruction(20'h00002, {8'h0E, op});
            // MOVWF 0x000
            load_instruction(20'h00004, 16'h6E00);
            // RRCF 0x000, W
            load_instruction(20'h00006, 16'h3000);
            // MOVWF 0x001
            load_instruction(20'h00008, 16'h6E01);
            // GOTO $
            load_instruction(20'h0000A, 16'hEF00);
            load_instruction(20'h0000C, 16'hF000);

            do_reset();
            run_core(50);

            check_wreg(expected_result, $sformatf("RRC 0x%02h carry_in=%b", op, carry_in));
            check_carry(expected_c_bit, $sformatf("RRC carry 0x%02h carry_in=%b", op, carry_in));
            check_zero(expected_z_bit, $sformatf("RRC zero 0x%02h carry_in=%b", op, carry_in));
            check_negative(expected_n_bit, $sformatf("RRC negative 0x%02h carry_in=%b", op, carry_in));
        end
    endtask

    task automatic test_alu_rlc();
        logic [7:0] op, expected_result;
        logic expected_c_bit, expected_z_bit, expected_n_bit;
        logic carry_in;
        integer i;

        $display("Test: ALU RLC (Rotate Left through Carry)");

        for (i = 0; i < 6; i++) begin
            case (i)
                0: begin op = 8'h55; carry_in = 1'b0; end
                1: begin op = 8'hAA; carry_in = 1'b0; end
                2: begin op = 8'h80; carry_in = 1'b0; end
                3: begin op = 8'h01; carry_in = 1'b0; end
                4: begin op = 8'h55; carry_in = 1'b1; end
                5: begin op = 8'h00; carry_in = 1'b1; end
            endcase

            expected_result = {op[6:0], carry_in};
            expected_c_bit = op[7];
            expected_z_bit = (expected_result == 8'h00);
            expected_n_bit = expected_result[7];

            init_memory();
            if (carry_in)
                load_instruction(20'h00000, 16'h8FD8);  // BSF STATUS, 0
            else
                load_instruction(20'h00000, 16'h9FD8);  // BCF STATUS, 0
            // MOVLW op
            load_instruction(20'h00002, {8'h0E, op});
            // MOVWF 0x000
            load_instruction(20'h00004, 16'h6E00);
            // RLCF 0x000, W
            load_instruction(20'h00006, 16'h3400);
            // MOVWF 0x001
            load_instruction(20'h00008, 16'h6E01);
            // GOTO $
            load_instruction(20'h0000A, 16'hEF00);
            load_instruction(20'h0000C, 16'hF000);

            do_reset();
            run_core(50);

            check_wreg(expected_result, $sformatf("RLC 0x%02h carry_in=%b", op, carry_in));
            check_carry(expected_c_bit, $sformatf("RLC carry 0x%02h carry_in=%b", op, carry_in));
            check_zero(expected_z_bit, $sformatf("RLC zero 0x%02h carry_in=%b", op, carry_in));
            check_negative(expected_n_bit, $sformatf("RLC negative 0x%02h carry_in=%b", op, carry_in));
        end
    endtask

    task automatic test_alu_rrnc();
        logic [7:0] op, expected_result;
        logic expected_z_bit, expected_n_bit;
        integer i;

        $display("Test: ALU RRN C (Rotate Right No Carry)");

        for (i = 0; i < 5; i++) begin
            case (i)
                0: op = 8'h55;
                1: op = 8'hAA;
                2: op = 8'h01;
                3: op = 8'h80;
                4: op = 8'h00;
            endcase

            expected_result = {op[0], op[7:1]};
            expected_z_bit = (expected_result == 8'h00);
            expected_n_bit = expected_result[7];

            init_memory();
            // MOVLW op
            load_instruction(20'h00000, {8'h0E, op});
            // MOVWF 0x000
            load_instruction(20'h00002, 16'h6E00);
            // RRNCF 0x000, W
            load_instruction(20'h00004, 16'h4000);
            // MOVWF 0x001
            load_instruction(20'h00006, 16'h6E01);
            // GOTO $
            load_instruction(20'h00008, 16'hEF00);
            load_instruction(20'h0000A, 16'hF000);

            do_reset();
            run_core(50);

            check_wreg(expected_result, $sformatf("RRN C 0x%02h", op));
            check_zero(expected_z_bit, $sformatf("RRN C zero 0x%02h", op));
            check_negative(expected_n_bit, $sformatf("RRN C negative 0x%02h", op));
        end
    endtask

    task automatic test_alu_rlnc();
        logic [7:0] op, expected_result;
        logic expected_z_bit, expected_n_bit;
        integer i;

        $display("Test: ALU RLNC (Rotate Left No Carry)");

        for (i = 0; i < 5; i++) begin
            case (i)
                0: op = 8'h55;
                1: op = 8'hAA;
                2: op = 8'h80;
                3: op = 8'h01;
                4: op = 8'h00;
            endcase

            expected_result = {op[6:0], op[7]};
            expected_z_bit = (expected_result == 8'h00);
            expected_n_bit = expected_result[7];

            init_memory();
            // MOVLW op
            load_instruction(20'h00000, {8'h0E, op});
            // MOVWF 0x000
            load_instruction(20'h00002, 16'h6E00);
            // RLNCF 0x000, W
            load_instruction(20'h00004, 16'h4400);
            // MOVWF 0x001
            load_instruction(20'h00006, 16'h6E01);
            // GOTO $
            load_instruction(20'h00008, 16'hEF00);
            load_instruction(20'h0000A, 16'hF000);

            do_reset();
            run_core(50);

            check_wreg(expected_result, $sformatf("RLNC 0x%02h", op));
            check_zero(expected_z_bit, $sformatf("RLNC zero 0x%02h", op));
            check_negative(expected_n_bit, $sformatf("RLNC negative 0x%02h", op));
        end
    endtask

    task automatic test_alu_swap();
        logic [7:0] op, expected_result;
        integer i;

        $display("Test: ALU SWAP");

        for (i = 0; i < 5; i++) begin
            case (i)
                0: op = 8'h12;
                1: op = 8'hAB;
                2: op = 8'hF0;
                3: op = 8'h0F;
                4: op = 8'h00;
            endcase

            expected_result = {op[3:0], op[7:4]};

            init_memory();
            // MOVLW op
            load_instruction(20'h00000, {8'h0E, op});
            // MOVWF 0x000
            load_instruction(20'h00002, 16'h6E00);
            // SWAPF 0x000, W
            load_instruction(20'h00004, 16'h3800);
            // MOVWF 0x001
            load_instruction(20'h00006, 16'h6E01);
            // GOTO $
            load_instruction(20'h00008, 16'hEF00);
            load_instruction(20'h0000A, 16'hF000);

            do_reset();
            run_core(50);

            check_wreg(expected_result, $sformatf("SWAP 0x%02h", op));
        end
    endtask

    task automatic test_alu_and();
        logic [7:0] op1, op2, expected_result;
        logic expected_z_bit, expected_n_bit;
        integer i;

        $display("Test: ALU AND");

        for (i = 0; i < 8; i++) begin
            case (i)
                0: begin op1 = 8'hFF; op2 = 8'hFF; end
                1: begin op1 = 8'hFF; op2 = 8'h00; end
                2: begin op1 = 8'h00; op2 = 8'hFF; end
                3: begin op1 = 8'h55; op2 = 8'hAA; end
                4: begin op1 = 8'h12; op2 = 8'h34; end
                5: begin op1 = 8'hF0; op2 = 8'h0F; end
                6: begin op1 = 8'h80; op2 = 8'h80; end
                7: begin op1 = 8'h7F; op2 = 8'hFF; end
            endcase

            expected_result = op1 & op2;
            expected_z_bit = (expected_result == 8'h00);
            expected_n_bit = expected_result[7];

            init_memory();
            // MOVLW op1
            load_instruction(20'h00000, {8'h0E, op1});
            // MOVWF 0x000
            load_instruction(20'h00002, 16'h6E00);
            // MOVLW op2
            load_instruction(20'h00004, {8'h0E, op2});
            // ANDWF 0x000, W
            load_instruction(20'h00006, 16'h1400);
            // MOVWF 0x001
            load_instruction(20'h00008, 16'h6E01);
            // GOTO $
            load_instruction(20'h0000A, 16'hEF00);
            load_instruction(20'h0000C, 16'hF000);

            do_reset();
            run_core(50);

            check_wreg(expected_result, $sformatf("AND 0x%02h & 0x%02h", op1, op2));
            check_zero(expected_z_bit, $sformatf("AND zero 0x%02h & 0x%02h", op1, op2));
            check_negative(expected_n_bit, $sformatf("AND negative 0x%02h & 0x%02h", op1, op2));
        end
    endtask

    task automatic test_alu_ior();
        logic [7:0] op1, op2, expected_result;
        logic expected_z_bit, expected_n_bit;
        integer i;

        $display("Test: ALU IOR (OR)");

        for (i = 0; i < 8; i++) begin
            case (i)
                0: begin op1 = 8'hFF; op2 = 8'hFF; end
                1: begin op1 = 8'h00; op2 = 8'h00; end
                2: begin op1 = 8'h55; op2 = 8'hAA; end
                3: begin op1 = 8'h12; op2 = 8'h34; end
                4: begin op1 = 8'hF0; op2 = 8'h0F; end
                5: begin op1 = 8'h80; op2 = 8'h00; end
                6: begin op1 = 8'h00; op2 = 8'h01; end
                7: begin op1 = 8'h7F; op2 = 8'h80; end
            endcase

            expected_result = op1 | op2;
            expected_z_bit = (expected_result == 8'h00);
            expected_n_bit = expected_result[7];

            init_memory();
            // MOVLW op1
            load_instruction(20'h00000, {8'h0E, op1});
            // MOVWF 0x000
            load_instruction(20'h00002, 16'h6E00);
            // MOVLW op2
            load_instruction(20'h00004, {8'h0E, op2});
            // IORWF 0x000, W
            load_instruction(20'h00006, 16'h1000);
            // MOVWF 0x001
            load_instruction(20'h00008, 16'h6E01);
            // GOTO $
            load_instruction(20'h0000A, 16'hEF00);
            load_instruction(20'h0000C, 16'hF000);

            do_reset();
            run_core(50);

            check_wreg(expected_result, $sformatf("IOR 0x%02h | 0x%02h", op1, op2));
            check_zero(expected_z_bit, $sformatf("IOR zero 0x%02h | 0x%02h", op1, op2));
            check_negative(expected_n_bit, $sformatf("IOR negative 0x%02h | 0x%02h", op1, op2));
        end
    endtask

    task automatic test_alu_xor();
        logic [7:0] op1, op2, expected_result;
        logic expected_z_bit, expected_n_bit;
        integer i;

        $display("Test: ALU XOR");

        for (i = 0; i < 8; i++) begin
            case (i)
                0: begin op1 = 8'hFF; op2 = 8'hFF; end
                1: begin op1 = 8'hFF; op2 = 8'h00; end
                2: begin op1 = 8'h00; op2 = 8'h00; end
                3: begin op1 = 8'h55; op2 = 8'hAA; end
                4: begin op1 = 8'h12; op2 = 8'h34; end
                5: begin op1 = 8'hF0; op2 = 8'h0F; end
                6: begin op1 = 8'h80; op2 = 8'h80; end
                7: begin op1 = 8'h7F; op2 = 8'hFF; end
            endcase

            expected_result = op1 ^ op2;
            expected_z_bit = (expected_result == 8'h00);
            expected_n_bit = expected_result[7];

            init_memory();
            // MOVLW op1
            load_instruction(20'h00000, {8'h0E, op1});
            // MOVWF 0x000
            load_instruction(20'h00002, 16'h6E00);
            // MOVLW op2
            load_instruction(20'h00004, {8'h0E, op2});
            // XORWF 0x000, W
            load_instruction(20'h00006, 16'h1800);
            // MOVWF 0x001
            load_instruction(20'h00008, 16'h6E01);
            // GOTO $
            load_instruction(20'h0000A, 16'hEF00);
            load_instruction(20'h0000C, 16'hF000);

            do_reset();
            run_core(50);

            check_wreg(expected_result, $sformatf("XOR 0x%02h ^ 0x%02h", op1, op2));
            check_zero(expected_z_bit, $sformatf("XOR zero 0x%02h ^ 0x%02h", op1, op2));
            check_negative(expected_n_bit, $sformatf("XOR negative 0x%02h ^ 0x%02h", op1, op2));
        end
    endtask

    task automatic test_alu_mul();
        logic [7:0] op1, op2;
        logic [15:0] expected_result;
        integer i;

        $display("Test: ALU MUL (Multiply)");

        for (i = 0; i < 8; i++) begin
            case (i)
                0: begin op1 = 8'h00; op2 = 8'h00; end
                1: begin op1 = 8'h01; op2 = 8'h01; end
                2: begin op1 = 8'h02; op2 = 8'h03; end
                3: begin op1 = 8'hFF; op2 = 8'hFF; end
                4: begin op1 = 8'h80; op2 = 8'h02; end
                5: begin op1 = 8'h10; op2 = 8'h10; end
                6: begin op1 = 8'h55; op2 = 8'hAA; end
                7: begin op1 = 8'h12; op2 = 8'h34; end
            endcase

            expected_result = op1 * op2;

            init_memory();
            // MOVLW op1
            load_instruction(20'h00000, {8'h0E, op1});
            // MOVWF 0x000
            load_instruction(20'h00002, 16'h6E00);
            // MOVLW op2
            load_instruction(20'h00004, {8'h0E, op2});
            // MULWF 0x000
            load_instruction(20'h00006, 16'h0200);
            // MOVFF PRODL, 0x001
            load_instruction(20'h00008, 16'hCFF3);  // MOVFF 0xFF3 (PRODL) to 0x001
            load_instruction(20'h0000A, 16'hF001);
            // MOVFF PRODH, 0x002
            load_instruction(20'h0000C, 16'hCFF4);  // MOVFF 0xFF4 (PRODH) to 0x002
            load_instruction(20'h0000E, 16'hF002);
            // GOTO $
            load_instruction(20'h00010, 16'hEF00);
            load_instruction(20'h00012, 16'hF000);

            do_reset();
            run_core(100);

            // Check PRODL and PRODH via memory
            if (data_mem[12'h001] !== expected_result[7:0]) begin
                $fatal(1, "FAIL: [REQ_ALU_EXECUTION] MUL 0x%02h*0x%02h: PRODL mismatch. Expected 0x%02h, got 0x%02h",
                       op1, op2, expected_result[7:0], data_mem[12'h001]);
            end
            if (data_mem[12'h002] !== expected_result[15:8]) begin
                $fatal(1, "FAIL: [REQ_ALU_EXECUTION] MUL 0x%02h*0x%02h: PRODH mismatch. Expected 0x%02h, got 0x%02h",
                       op1, op2, expected_result[15:8], data_mem[12'h002]);
            end
        end
    endtask

    task automatic test_add_zero_operands();
        $display("Test: ADD with zero operands");
        init_memory();
        // MOVLW 0x00
        load_instruction(20'h00000, 16'h0E00);
        // MOVWF 0x000
        load_instruction(20'h00002, 16'h6E00);
        // MOVLW 0x00
        load_instruction(20'h00004, 16'h0E00);
        // ADDWF 0x000, W
        load_instruction(20'h00006, 16'h2400);
        // MOVWF 0x001
        load_instruction(20'h00008, 16'h6E01);
        // GOTO $
        load_instruction(20'h0000A, 16'hEF00);
        load_instruction(20'h0000C, 16'hF000);

        do_reset();
        run_core(50);

        check_wreg(8'h00, "add_zero_operands result");
        check_carry(1'b0, "add_zero_operands carry");
        check_zero(1'b1, "add_zero_operands zero");
        check_negative(1'b0, "add_zero_operands negative");
        check_overflow(1'b0, "add_zero_operands overflow");
        check_digit_carry(1'b0, "add_zero_operands digit carry");
    endtask

    task automatic test_add_maximum_operands();
        $display("Test: ADD with maximum operands (0xFF + 0xFF)");
        init_memory();
        // MOVLW 0xFF
        load_instruction(20'h00000, 16'h0EFF);
        // MOVWF 0x000
        load_instruction(20'h00002, 16'h6E00);
        // MOVLW 0xFF
        load_instruction(20'h00004, 16'h0EFF);
        // ADDWF 0x000, W
        load_instruction(20'h00006, 16'h2400);
        // MOVWF 0x001
        load_instruction(20'h00008, 16'h6E01);
        // GOTO $
        load_instruction(20'h0000A, 16'hEF00);
        load_instruction(20'h0000C, 16'hF000);

        do_reset();
        run_core(50);

        check_wreg(8'hFE, "add_maximum_operands result");
        check_carry(1'b1, "add_maximum_operands carry");
        check_zero(1'b0, "add_maximum_operands zero");
        check_negative(1'b1, "add_maximum_operands negative");
        check_overflow(1'b0, "add_maximum_operands overflow");
        check_digit_carry(1'b1, "add_maximum_operands digit carry");
    endtask

    task automatic test_subtract_equal_operands();
        $display("Test: SUB with equal operands");
        init_memory();
        // MOVLW 0x55
        load_instruction(20'h00000, 16'h0E55);
        // MOVWF 0x000
        load_instruction(20'h00002, 16'h6E00);
        // MOVLW 0x55
        load_instruction(20'h00004, 16'h0E55);
        // SUBWF 0x000, W
        load_instruction(20'h00006, 16'h5C00);
        // MOVWF 0x001
        load_instruction(20'h00008, 16'h6E01);
        // GOTO $
        load_instruction(20'h0000A, 16'hEF00);
        load_instruction(20'h0000C, 16'hF000);

        do_reset();
        run_core(50);

        check_wreg(8'h00, "subtract_equal_operands result");
        check_carry(1'b1, "subtract_equal_operands carry");  // No borrow
        check_zero(1'b1, "subtract_equal_operands zero");
        check_negative(1'b0, "subtract_equal_operands negative");
        check_overflow(1'b0, "subtract_equal_operands overflow");
        check_digit_carry(1'b1, "subtract_equal_operands digit carry");
    endtask

    task automatic test_subtract_smaller_target();
        $display("Test: SUB with smaller target (0x01 - 0x02)");
        init_memory();
        // MOVLW 0x01
        load_instruction(20'h00000, 16'h0E01);
        // MOVWF 0x000
        load_instruction(20'h00002, 16'h6E00);
        // MOVLW 0x02
        load_instruction(20'h00004, 16'h0E02);
        // SUBWF 0x000, W
        load_instruction(20'h00006, 16'h5C00);
        // MOVWF 0x001
        load_instruction(20'h00008, 16'h6E01);
        // GOTO $
        load_instruction(20'h0000A, 16'hEF00);
        load_instruction(20'h0000C, 16'hF000);

        do_reset();
        run_core(50);

        check_wreg(8'hFF, "subtract_smaller_target result");
        check_carry(1'b0, "subtract_smaller_target carry");  // Borrow occurred
        check_zero(1'b0, "subtract_smaller_target zero");
        check_negative(1'b1, "subtract_smaller_target negative");
        check_overflow(1'b0, "subtract_smaller_target overflow");
        check_digit_carry(1'b0, "subtract_smaller_target digit carry");
    endtask

    // Main test sequence
    initial begin
        $display("==============================================");
        $display("Starting REQ_ALU_EXECUTION Testbench");
        $display("==============================================");

        // Initialize
        init_memory();
        do_reset();

        // Start bus responders
        fork
            iwb_responder();
            dwb_responder();
        join_none

        // Run all ALU tests
        test_alu_add();
        test_alu_addc();
        test_alu_sub();
        test_alu_subc();
        test_alu_neg();
        test_alu_rrc();
        test_alu_rlc();
        test_alu_rrnc();
        test_alu_rlnc();
        test_alu_swap();
        test_alu_and();
        test_alu_ior();
        test_alu_xor();
        test_alu_mul();

        // Corner cases
        test_add_zero_operands();
        test_add_maximum_operands();
        test_subtract_equal_operands();
        test_subtract_smaller_target();

        $display("==============================================");
        $display("PASS: [REQ_ALU_EXECUTION]");
        $display("ALL TESTS PASSED");
        $display("==============================================");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #1000000;
        $fatal(1, "FAIL: [REQ_ALU_EXECUTION] Global timeout reached");
    end

endmodule
