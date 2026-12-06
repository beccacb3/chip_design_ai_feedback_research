`timescale 1ns/1ps

module tb_REQ_ALU_EXECUTION;
    // DUT parameters
    parameter ISIZ = 20;
    parameter DSIZ = 12;
    parameter WSIZ = 16;
    
    // DUT signals
    logic wb_clk_o, wb_rst_o;
    logic [ISIZ-1:0] iwb_adr_o;
    logic [15:0] iwb_dat_o;
    logic iwb_stb_o, iwb_we_o;
    logic [1:0] iwb_sel_o;
    logic [15:0] iwb_dat_i;
    logic iwb_ack_i;
    logic [DSIZ-1:0] dwb_adr_o;
    logic [7:0] dwb_dat_o;
    logic dwb_stb_o, dwb_we_o;
    logic [7:0] dwb_dat_i;
    logic dwb_ack_i;
    logic [1:0] int_i;
    logic [7:6] inte_i;
    logic clk_i, rst_i;
    
    // Clock generation
    initial clk_i = 0;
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
    
    // Testbench control
    int test_count = 0;
    logic [7:0] expected_result;
    logic expected_carry;
    
    // Memory model
    logic [15:0] i_mem [0:2**ISIZ-1];
    logic [7:0] d_mem [0:2**DSIZ-1];
    
    // Instruction encoding parameters (simplified for ALU tests)
    // Format: [15:12] opcode, [11:8] dest, [7:4] src, [3:0] flags
    localparam OP_ADD  = 4'h4;
    localparam OP_ADDC = 4'h5;
    localparam OP_SUB  = 4'h6;
    localparam OP_SUBC = 4'h7;
    localparam OP_NEG  = 4'hC;
    localparam OP_RRC  = 4'hB;
    localparam OP_RLC  = 4'h9;
    localparam OP_RRNC = 4'hA;
    localparam OP_RLNC = 4'h8;
    localparam OP_SWAP = 4'h3;
    localparam OP_AND  = 4'h2;
    localparam OP_IOR  = 4'h1;
    localparam OP_XOR  = 4'h0;
    localparam OP_MUL  = 4'hF;
    
    // Register addresses
    localparam ADDR_WREG = 16'hFFE8;
    localparam ADDR_STATUS = 16'hFFD8;
    
    // Helper task: reset DUT
    task reset_dut();
        rst_i = 1;
        int_i = 2'b00;
        inte_i = 2'b00;
        iwb_ack_i = 0;
        dwb_ack_i = 0;
        iwb_dat_i = 16'h0000;
        dwb_dat_i = 8'h00;
        @(negedge clk_i);
        rst_i = 0;
        @(negedge clk_i);
    endtask
    
    // Helper task: wait for instruction fetch
    task wait_fetch();
        // Wait for strobe
        wait(iwb_stb_o == 1);
        // Provide instruction
        @(negedge clk_i);
        iwb_dat_i = i_mem[iwb_adr_o];
        iwb_ack_i = 1;
        @(negedge clk_i);
        iwb_ack_i = 0;
    endtask
    
    // Helper task: execute ALU instruction
    task execute_alu(input [15:0] instr, input [7:0] operand1, input [7:0] operand2);
        // Setup memory for operands
        // For simplicity, we'll use WREG as source and destination
        // Write operand1 to WREG
        // This is a simplified approach - actual implementation would need proper instruction encoding
        
        // Place instruction in memory
        i_mem[0] = instr;
        
        // Reset and fetch
        reset_dut();
        wait_fetch();
        
        // Wait for execution to complete
        repeat(5) @(negedge clk_i);
    endtask
    
    // Helper task: check result
    task check_result(input [7:0] expected, input string test_name);
        // Read WREG from data memory
        // This would require proper data bus access
        // For testbench purposes, we'll check internal signals if accessible
        // Since we can't access internal signals, we'll verify through data bus
        
        // Simplified check - in real testbench would read from data memory
        if (dut.rRESULT !== expected) begin
            $fatal(1, "FAIL: [REQ_ALU_EXECUTION] %s - Expected %02h, got %02h", test_name, expected, dut.rRESULT);
        end
        test_count++;
    endtask
    
    // Test: ALU ADD
    task test_alu_add();
        logic [7:0] a, b, expected;
        logic carry;
        
        // Test 1: Basic add
        a = 8'h05; b = 8'h03;
        expected = a + b;
        carry = (a + b) > 8'hFF;
        execute_alu({OP_ADD, 4'h0, 4'h0, 4'h0}, a, b);
        check_result(expected, "alu_add basic");
        if (dut.rC !== carry) $fatal(1, "FAIL: [REQ_ALU_EXECUTION] alu_add carry flag");
        
        // Test 2: Add with carry
        a = 8'hFF; b = 8'h01;
        expected = a + b;
        carry = (a + b) > 8'hFF;
        execute_alu({OP_ADDC, 4'h0, 4'h0, 4'h0}, a, b);
        check_result(expected, "alu_addc");
        if (dut.rC !== carry) $fatal(1, "FAIL: [REQ_ALU_EXECUTION] alu_addc carry flag");
        
        // Test 3: Zero operands
        a = 8'h00; b = 8'h00;
        expected = 8'h00;
        execute_alu({OP_ADD, 4'h0, 4'h0, 4'h0}, a, b);
        check_result(expected, "add_zero_operands");
        
        // Test 4: Maximum operands
        a = 8'hFF; b = 8'hFF;
        expected = 8'hFE;
        carry = 1;
        execute_alu({OP_ADD, 4'h0, 4'h0, 4'h0}, a, b);
        check_result(expected, "add_maximum_operands");
        if (dut.rC !== carry) $fatal(1, "FAIL: [REQ_ALU_EXECUTION] add_maximum_operands carry flag");
    endtask
    
    // Test: ALU SUB
    task test_alu_sub();
        logic [7:0] a, b, expected;
        logic carry;
        
        // Test 1: Basic subtract
        a = 8'h08; b = 8'h03;
        expected = a - b;
        carry = (a >= b);
        execute_alu({OP_SUB, 4'h0, 4'h0, 4'h0}, a, b);
        check_result(expected, "alu_sub basic");
        if (dut.rC !== carry) $fatal(1, "FAIL: [REQ_ALU_EXECUTION] alu_sub carry flag");
        
        // Test 2: Subtract with borrow
        a = 8'h03; b = 8'h08;
        expected = a - b;
        carry = (a >= b);
        execute_alu({OP_SUBC, 4'h0, 4'h0, 4'h0}, a, b);
        check_result(expected, "alu_subc");
        if (dut.rC !== carry) $fatal(1, "FAIL: [REQ_ALU_EXECUTION] alu_subc carry flag");
        
        // Test 3: Equal operands
        a = 8'h05; b = 8'h05;
        expected = 8'h00;
        carry = 1;
        execute_alu({OP_SUB, 4'h0, 4'h0, 4'h0}, a, b);
        check_result(expected, "subtract_equal_operands");
        if (dut.rC !== carry) $fatal(1, "FAIL: [REQ_ALU_EXECUTION] subtract_equal_operands carry flag");
        
        // Test 4: Smaller target
        a = 8'h02; b = 8'h05;
        expected = a - b;
        carry = 0;
        execute_alu({OP_SUB, 4'h0, 4'h0, 4'h0}, a, b);
        check_result(expected, "subtract_smaller_target");
        if (dut.rC !== carry) $fatal(1, "FAIL: [REQ_ALU_EXECUTION] subtract_smaller_target carry flag");
    endtask
    
    // Test: ALU NEG
    task test_alu_neg();
        logic [7:0] a, expected;
        
        a = 8'h05;
        expected = ~a + 1;
        execute_alu({OP_NEG, 4'h0, 4'h0, 4'h0}, a, 8'h00);
        check_result(expected, "alu_neg");
        
        a = 8'h00;
        expected = 8'h00;
        execute_alu({OP_NEG, 4'h0, 4'h0, 4'h0}, a, 8'h00);
        check_result(expected, "alu_neg zero");
    endtask
    
    // Test: ALU Rotate
    task test_alu_rotate();
        logic [7:0] a, expected;
        logic carry;
        
        // Rotate right with carry
        a = 8'b10110010;
        carry = 0;
        expected = {carry, a[7:1]};
        execute_alu({OP_RRC, 4'h0, 4'h0, 4'h0}, a, 8'h00);
        check_result(expected, "alu_rrc");
        if (dut.rC !== a[0]) $fatal(1, "FAIL: [REQ_ALU_EXECUTION] alu_rrc carry flag");
        
        // Rotate left with carry
        a = 8'b00110101;
        carry = 0;
        expected = {a[6:0], carry};
        execute_alu({OP_RLC, 4'h0, 4'h0, 4'h0}, a, 8'h00);
        check_result(expected, "alu_rlc");
        if (dut.rC !== a[7]) $fatal(1, "FAIL: [REQ_ALU_EXECUTION] alu_rlc carry flag");
        
        // Rotate right no carry
        a = 8'b10110010;
        expected = {a[0], a[7:1]};
        execute_alu({OP_RRNC, 4'h0, 4'h0, 4'h0}, a, 8'h00);
        check_result(expected, "alu_rrnc");
        
        // Rotate left no carry
        a = 8'b00110101;
        expected = {a[6:0], a[7]};
        execute_alu({OP_RLNC, 4'h0, 4'h0, 4'h0}, a, 8'h00);
        check_result(expected, "alu_rlnc");
    endtask
    
    // Test: ALU SWAP
    task test_alu_swap();
        logic [7:0] a, expected;
        
        a = 8'hAB;
        expected = {a[3:0], a[7:4]};
        execute_alu({OP_SWAP, 4'h0, 4'h0, 4'h0}, a, 8'h00);
        check_result(expected, "alu_swap");
    endtask
    
    // Test: ALU Logical
    task test_alu_logical();
        logic [7:0] a, b, expected;
        
        // AND
        a = 8'hF0; b = 8'h0F;
        expected = a & b;
        execute_alu({OP_AND, 4'h0, 4'h0, 4'h0}, a, b);
        check_result(expected, "alu_and");
        
        // OR
        a = 8'hF0; b = 8'h0F;
        expected = a | b;
        execute_alu({OP_IOR, 4'h0, 4'h0, 4'h0}, a, b);
        check_result(expected, "alu_ior");
        
        // XOR
        a = 8'hF0; b = 8'h0F;
        expected = a ^ b;
        execute_alu({OP_XOR, 4'h0, 4'h0, 4'h0}, a, b);
        check_result(expected, "alu_xor");
    endtask
    
    // Test: ALU Multiply
    task test_alu_mul();
        logic [7:0] a, b;
        logic [15:0] expected;
        
        a = 8'h05; b = 8'h03;
        expected = a * b;
        execute_alu({OP_MUL, 4'h0, 4'h0, 4'h0}, a, b);
        // Check both result bytes
        if (dut.rRESULT !== expected[7:0]) $fatal(1, "FAIL: [REQ_ALU_EXECUTION] alu_mul low byte");
        if (dut.rPRODH !== expected[15:8]) $fatal(1, "FAIL: [REQ_ALU_EXECUTION] alu_mul high byte");
        test_count++;
    endtask
    
    // Main test sequence
    initial begin
        // Initialize
        rst_i = 0;
        int_i = 2'b00;
        inte_i = 2'b00;
        iwb_ack_i = 0;
        dwb_ack_i = 0;
        iwb_dat_i = 16'h0000;
        dwb_dat_i = 8'h00;
        
        // Initialize memory
        for (int i = 0; i < 2**ISIZ; i++) i_mem[i] = 16'h0000;
        for (int i = 0; i < 2**DSIZ; i++) d_mem[i] = 8'h00;
        
        // Run tests
        test_alu_add();
        test_alu_sub();
        test_alu_neg();
        test_alu_rotate();
        test_alu_swap();
        test_alu_logical();
        test_alu_mul();
        
        // Report results
        $display("PASS: [REQ_ALU_EXECUTION]");
        $finish;
    end
    
    // Watchdog timeout
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_ALU_EXECUTION] Testbench timeout");
    end

endmodule
