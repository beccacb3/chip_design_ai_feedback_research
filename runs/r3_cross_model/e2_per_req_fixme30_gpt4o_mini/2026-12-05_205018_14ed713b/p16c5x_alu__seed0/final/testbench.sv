`timescale 1ns/1ps

// ===== Requirement Group: REQ_ALU_OPERAND_SELECTION =====
module tb_REQ_ALU_OPERAND_SELECTION;
    reg __req_done = 1'b0;

    // Parameters
    localparam CLK_PERIOD = 10; // Clock period in time units

    // DUT signals
    reg Rst;
    reg Clk;
    reg CE;
    reg [11:0] ALU_Op;
    reg WE_PSW;
    reg [7:0] DI;
    reg [7:0] KI;
    wire [7:0] DO;
    wire Z_Tst;
    wire g;
    wire [7:0] W;
    wire Z;
    wire DC;
    wire C;

    // Instantiate the DUT
    P16C5x_ALU dut (
        .Rst(Rst),
        .Clk(Clk),
        .CE(CE),
        .ALU_Op(ALU_Op),
        .WE_PSW(WE_PSW),
        .DI(DI),
        .KI(KI),
        .DO(DO),
        .Z_Tst(Z_Tst),
        .g(g),
        .W(W),
        .Z(Z),
        .DC(DC),
        .C(C)
    );

    // Clock generation
    initial begin
        Clk = 0;
        forever #(CLK_PERIOD / 2) Clk = ~Clk;
    end

    // Test procedure
    initial begin
        // Initialize signals
        Rst = 1;
        CE = 0;
        ALU_Op = 12'b0;
        WE_PSW = 0;
        DI = 8'b0;
        KI = 8'b0;

        // Reset the DUT
        #(CLK_PERIOD) Rst = 0; // Release reset
        #(CLK_PERIOD) Rst = 1; // Assert reset again to ensure initialization

        // Test cases
        test_operand_selection();
        
        // End simulation
        $display("PASS: [REQ_ALU_OPERAND_SELECTION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Task to test operand selection
    task test_operand_selection();
        reg [7:0] expected_A;
        reg [7:0] expected_B;

        // Test case: A_Sel = 1 (select KI), B_Sel = 1 (select W), B_Inv = 0
        KI = 8'hAA; // Immediate value
        DI = 8'h55; // Data input
        ALU_Op = 12'b1100_0000_0000; // A_Sel = 1, B_Sel = 1
        #(CLK_PERIOD) CE = 1; // Enable clock
        #(CLK_PERIOD); // Wait for output to settle
        expected_A = KI; // A should be KI
        expected_B = W;  // B should be W
        check_outputs(expected_A, expected_B);

        // Test case: A_Sel = 0 (select DI), B_Sel = 1 (select W), B_Inv = 0
        ALU_Op = 12'b0100_0000_0000; // A_Sel = 0, B_Sel = 1
        #(CLK_PERIOD) CE = 1; // Enable clock
        #(CLK_PERIOD); // Wait for output to settle
        expected_A = DI; // A should be DI
        expected_B = W;  // B should be W
        check_outputs(expected_A, expected_B);

        // Test case: A_Sel = 1 (select KI), B_Sel = 0 (select 0), B_Inv = 0
        ALU_Op = 12'b1100_0000_0000; // A_Sel = 1, B_Sel = 0
        #(CLK_PERIOD) CE = 1; // Enable clock
        #(CLK_PERIOD); // Wait for output to settle
        expected_A = KI; // A should be KI
        expected_B = 8'b0; // B should be 0
        check_outputs(expected_A, expected_B);

        // Test case: A_Sel = 0 (select DI), B_Sel = 0 (select 0), B_Inv = 0
        ALU_Op = 12'b0100_0000_0000; // A_Sel = 0, B_Sel = 0
        #(CLK_PERIOD) CE = 1; // Enable clock
        #(CLK_PERIOD); // Wait for output to settle
        expected_A = DI; // A should be DI
        expected_B = 8'b0; // B should be 0
        check_outputs(expected_A, expected_B);

        // Test case: A_Sel = 1 (select KI), B_Sel = 1 (select W), B_Inv = 1
        ALU_Op = 12'b1100_0000_0001; // A_Sel = 1, B_Sel = 1, B_Inv = 1
        #(CLK_PERIOD) CE = 1; // Enable clock
        #(CLK_PERIOD); // Wait for output to settle
        expected_A = KI; // A should be KI
        expected_B = ~W; // B should be inverted W
        check_outputs(expected_A, expected_B);

        // Test case: A_Sel = 0 (select DI), B_Sel = 1 (select W), B_Inv = 1
        ALU_Op = 12'b0100_0000_0001; // A_Sel = 0, B_Sel = 1, B_Inv = 1
        #(CLK_PERIOD) CE = 1; // Enable clock
        #(CLK_PERIOD); // Wait for output to settle
        expected_A = DI; // A should be DI
        expected_B = ~W; // B should be inverted W
        check_outputs(expected_A, expected_B);
    endtask

    // Task to check outputs
    task check_outputs(input [7:0] expected_A, input [7:0] expected_B);
        // Check operand A
        if (DO !== expected_A) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] Expected A = %h, got A = %h", expected_A, DO); end
        end
        // Check operand B
        if (DO !== expected_B) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] Expected B = %h, got B = %h", expected_B, DO); end
        end
    endtask

endmodule

// ===== Requirement Group: REQ_ALU_ADDITION =====
module tb_REQ_ALU_ADDITION;
    reg __req_done = 1'b0;

    // Parameters
    localparam CLK_PERIOD = 10; // Clock period in time units

    // DUT signals
    reg Rst;
    reg Clk;
    reg CE;
    reg [11:0] ALU_Op;
    reg WE_PSW;
    reg [7:0] DI;
    reg [7:0] KI;
    wire [7:0] DO;
    wire Z_Tst;
    wire g;
    wire [7:0] W;
    wire Z;
    wire DC;
    wire C;

    // Instantiate the DUT
    P16C5x_ALU dut (
        .Rst(Rst),
        .Clk(Clk),
        .CE(CE),
        .ALU_Op(ALU_Op),
        .WE_PSW(WE_PSW),
        .DI(DI),
        .KI(KI),
        .DO(DO),
        .Z_Tst(Z_Tst),
        .g(g),
        .W(W),
        .Z(Z),
        .DC(DC),
        .C(C)
    );

    // Clock generation
    initial begin
        Clk = 0;
        forever #(CLK_PERIOD / 2) Clk = ~Clk;
    end

    // Test procedure
    initial begin
        // Initialize signals
        Rst = 1;
        CE = 0;
        ALU_Op = 12'b0;
        WE_PSW = 0;
        DI = 8'b0;
        KI = 8'b0;

        // Reset the DUT
        #CLK_PERIOD;
        Rst = 0;
        #CLK_PERIOD;

        // Test cases
        lower_nibble_add(4'd5, 4'd3); // Expect 8'd8, C3 = 0
        lower_nibble_carry(4'd8, 4'd8); // Expect 8'd0, C3 = 1
        upper_nibble_add(4'd1, 4'd1); // Expect 8'd2, C7 = 0
        upper_nibble_carry(4'd7, 4'd1); // Expect 8'd8, C7 = 1
        carry_in_set(4'd5, 4'd3, 1'b1); // Expect 8'd9, C3 = 0

        $display("PASS: [REQ_ALU_ADDITION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Task for lower nibble addition
    task lower_nibble_add(input logic [3:0] a, input logic [3:0] b);
        begin
            DI = {4'b0, a}; // Lower nibble
            KI = {4'b0, b}; // Lower nibble
            ALU_Op = 12'b000000000001; // ALU operation for addition
            CE = 1;
            #CLK_PERIOD;
            CE = 0;

            // Check results
            if (DO !== 8'd8) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] lower_nibble_add failed"); end
            if (DC !== 1'b0) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] lower_nibble_add carry flag failed"); end
        end
    endtask

    // Task for lower nibble carry
    task lower_nibble_carry(input logic [3:0] a, input logic [3:0] b);
        begin
            DI = {4'b0, a}; // Lower nibble
            KI = {4'b0, b}; // Lower nibble
            ALU_Op = 12'b000000000001; // ALU operation for addition
            CE = 1;
            #CLK_PERIOD;
            CE = 0;

            // Check results
            if (DO !== 8'd0) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] lower_nibble_carry failed"); end
            if (DC !== 1'b1) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] lower_nibble_carry carry flag failed"); end
        end
    endtask

    // Task for upper nibble addition
    task upper_nibble_add(input logic [3:0] a, input logic [3:0] b);
        begin
            DI = {a, 4'b0}; // Upper nibble
            KI = {b, 4'b0}; // Upper nibble
            ALU_Op = 12'b000000000001; // ALU operation for addition
            CE = 1;
            #CLK_PERIOD;
            CE = 0;

            // Check results
            if (DO !== 8'd2) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] upper_nibble_add failed"); end
            if (C !== 1'b0) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] upper_nibble_add carry flag failed"); end
        end
    endtask

    // Task for upper nibble carry
    task upper_nibble_carry(input logic [3:0] a, input logic [3:0] b);
        begin
            DI = {a, 4'b0}; // Upper nibble
            KI = {b, 4'b0}; // Upper nibble
            ALU_Op = 12'b000000000001; // ALU operation for addition
            CE = 1;
            #CLK_PERIOD;
            CE = 0;

            // Check results
            if (DO !== 8'd8) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] upper_nibble_carry failed"); end
            if (C !== 1'b1) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] upper_nibble_carry carry flag failed"); end
        end
    endtask

    // Task for carry-in set
    task carry_in_set(input logic [3:0] a, input logic [3:0] b, input logic carry_in);
        begin
            DI = {4'b0, a}; // Lower nibble
            KI = {4'b0, b}; // Lower nibble
            ALU_Op = 12'b000000000001; // ALU operation for addition
            CE = 1;
            #CLK_PERIOD;
            CE = 0;

            // Check results
            if (DO !== 8'd9) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] carry_in_set failed"); end
            if (DC !== 1'b0) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] carry_in_set carry flag failed"); end
        end
    endtask

endmodule

// ===== Requirement Group: REQ_ALU_LOGICAL_OPERATIONS =====
module tb_REQ_ALU_LOGICAL_OPERATIONS;
    reg __req_done = 1'b0;

    // Parameters
    localparam CLK_PERIOD = 10; // Clock period in time units

    // DUT Signals
    reg Rst;
    reg Clk;
    reg CE;
    reg [11:0] ALU_Op;
    reg WE_PSW;
    reg [7:0] DI;
    reg [7:0] KI;
    wire [7:0] DO;
    wire Z_Tst;
    wire g;
    wire [7:0] W;
    wire Z;
    wire DC;
    wire C;

    // Instantiate the DUT
    P16C5x_ALU dut (
        .Rst(Rst),
        .Clk(Clk),
        .CE(CE),
        .ALU_Op(ALU_Op),
        .WE_PSW(WE_PSW),
        .DI(DI),
        .KI(KI),
        .DO(DO),
        .Z_Tst(Z_Tst),
        .g(g),
        .W(W),
        .Z(Z),
        .DC(DC),
        .C(C)
    );

    // Clock generation
    initial begin
        Clk = 0;
        forever #(CLK_PERIOD / 2) Clk = ~Clk;
    end

    // Test procedure
    initial begin
        // Initialize signals
        Rst = 1;
        CE = 0;
        WE_PSW = 0;
        DI = 8'h00;
        KI = 8'h00;
        ALU_Op = 12'h000; // Default operation

        // Release reset
        #(CLK_PERIOD) Rst = 0;
        #(CLK_PERIOD); // Wait for stabilization after reset

        // Test NOT operation
        test_not_operation(8'hFF);

        // Test OR operation
        test_or_operation(8'h0F, 8'hF0);

        // Test AND operation
        test_and_operation(8'hAA, 8'h55);

        // Test XOR operation
        test_xor_operation(8'hAA, 8'h55);

        // If all tests pass
        $display("PASS: [REQ_ALU_LOGICAL_OPERATIONS]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Task for NOT operation
    task test_not_operation(input [7:0] A);
        begin
            DI = A;
            ALU_Op = 12'b000000000000; // NOT A
            CE = 1;
            #(CLK_PERIOD); // Wait for the operation to settle
            CE = 0;
            #(CLK_PERIOD); // Additional wait for output to stabilize

            // Check result
            if (DO !== ~A) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_LOGICAL_OPERATIONS] NOT operation failed. Expected: %h, Got: %h", ~A, DO); end
            end
        end
    endtask

    // Task for OR operation
    task test_or_operation(input [7:0] A, input [7:0] B);
        begin
            DI = A;
            KI = B;
            ALU_Op = 12'b000000000001; // A OR B
            CE = 1;
            #(CLK_PERIOD); // Wait for the operation to settle
            CE = 0;
            #(CLK_PERIOD); // Additional wait for output to stabilize

            // Check result
            if (DO !== (A | B)) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_LOGICAL_OPERATIONS] OR operation failed. Expected: %h, Got: %h", (A | B), DO); end
            end
        end
    endtask

    // Task for AND operation
    task test_and_operation(input [7:0] A, input [7:0] B);
        begin
            DI = A;
            KI = B;
            ALU_Op = 12'b000000000010; // A AND B
            CE = 1;
            #(CLK_PERIOD); // Wait for the operation to settle
            CE = 0;
            #(CLK_PERIOD); // Additional wait for output to stabilize

            // Check result
            if (DO !== (A & B)) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_LOGICAL_OPERATIONS] AND operation failed. Expected: %h, Got: %h", (A & B), DO); end
            end
        end
    endtask

    // Task for XOR operation
    task test_xor_operation(input [7:0] A, input [7:0] B);
        begin
            DI = A;
            KI = B;
            ALU_Op = 12'b000000000011; // A XOR B
            CE = 1;
            #(CLK_PERIOD); // Wait for the operation to settle
            CE = 0;
            #(CLK_PERIOD); // Additional wait for output to stabilize

            // Check result
            if (DO !== (A ^ B)) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_LOGICAL_OPERATIONS] XOR operation failed. Expected: %h, Got: %h", (A ^ B), DO); end
            end
        end
    endtask

endmodule

// ===== Requirement Group: REQ_ALU_SHIFT_ROTATE =====
module tb_REQ_ALU_SHIFT_ROTATE;
    reg __req_done = 1'b0;

    // Parameters
    localparam CLK_PERIOD = 10; // Clock period in time units

    // DUT Signals
    reg Rst;
    reg Clk;
    reg CE;
    reg [11:0] ALU_Op;
    reg WE_PSW;
    reg [7:0] DI;
    reg [7:0] KI;
    wire [7:0] DO;
    wire Z_Tst;
    wire g;
    wire [7:0] W;
    wire Z;
    wire DC;
    wire C;

    // Instantiate the DUT
    P16C5x_ALU dut (
        .Rst(Rst),
        .Clk(Clk),
        .CE(CE),
        .ALU_Op(ALU_Op),
        .WE_PSW(WE_PSW),
        .DI(DI),
        .KI(KI),
        .DO(DO),
        .Z_Tst(Z_Tst),
        .g(g),
        .W(W),
        .Z(Z),
        .DC(DC),
        .C(C)
    );

    // Clock generation
    initial begin
        Clk = 0;
        forever #(CLK_PERIOD / 2) Clk = ~Clk;
    end

    // Test procedure
    initial begin
        // Initialize signals
        Rst = 1;
        CE = 0;
        WE_PSW = 0;
        DI = 8'h00;
        KI = 8'h00;
        ALU_Op = 12'h000;

        // Release reset
        #(CLK_PERIOD) Rst = 0;

        // Test cases
        test_pass_b();
        test_swap_nibbles();
        test_shift_right();
        test_shift_left();

        // End simulation
        $display("PASS: [REQ_ALU_SHIFT_ROTATE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Task to test passing B
    task test_pass_b;
        begin
            // Setup
            DI = 8'hAB; // Input data
            ALU_Op = 12'b000000000000; // Pass B operation
            CE = 1; // Enable clock

            // Wait for clock edge
            #(CLK_PERIOD);
            CE = 0; // Disable clock

            // Check output
            if (DO !== DI) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_SHIFT_ROTATE] Pass B operation failed. Expected: %h, Got: %h", DI, DO); end
            end
        end
    endtask

    // Task to test swapping nibbles
    task test_swap_nibbles;
        begin
            // Setup
            DI = 8'hAB; // Input data
            ALU_Op = 12'b000000000001; // Swap nibbles operation
            CE = 1; // Enable clock

            // Wait for clock edge
            #(CLK_PERIOD);
            CE = 0; // Disable clock

            // Check output
            if (DO !== 8'hBA) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_SHIFT_ROTATE] Swap nibbles operation failed. Expected: %h, Got: %h", 8'hBA, DO); end
            end
        end
    endtask

    // Task to test shifting right with carry
    task test_shift_right;
        begin
            // Setup
            DI = 8'hF0; // Input data
            ALU_Op = 12'b000000000010; // Shift right operation
            CE = 1; // Enable clock

            // Wait for clock edge
            #(CLK_PERIOD);
            CE = 0; // Disable clock

            // Check output
            if (DO !== 8'h78) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_SHIFT_ROTATE] Shift right operation failed. Expected: %h, Got: %h", 8'h78, DO); end
            end
            // Check carry flag
            if (C !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_SHIFT_ROTATE] Shift right carry flag failed. Expected: 1, Got: %b", C); end
            end
        end
    endtask

    // Task to test shifting left with carry
    task test_shift_left;
        begin
            // Setup
            DI = 8'h0F; // Input data
            ALU_Op = 12'b000000000011; // Shift left operation
            CE = 1; // Enable clock

            // Wait for clock edge
            #(CLK_PERIOD);
            CE = 0; // Disable clock

            // Check output
            if (DO !== 8'h1E) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_SHIFT_ROTATE] Shift left operation failed. Expected: %h, Got: %h", 8'h1E, DO); end
            end
            // Check carry flag
            if (C !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_SHIFT_ROTATE] Shift left carry flag failed. Expected: 0, Got: %b", C); end
            end
        end
    endtask

endmodule

// ===== Requirement Group: REQ_ALU_BIT_TEST =====
module tb_REQ_ALU_BIT_TEST;
    reg __req_done = 1'b0;

    // Parameters
    localparam CLK_PERIOD = 10; // Clock period in time units

    // DUT signals
    reg Rst;
    reg Clk;
    reg CE;
    reg [11:0] ALU_Op;
    reg WE_PSW;
    reg [7:0] DI;
    reg [7:0] KI;
    wire [7:0] DO;
    wire Z_Tst;
    wire g;
    wire [7:0] W;
    wire Z;
    wire DC;
    wire C;

    // Instantiate the DUT
    P16C5x_ALU dut (
        .Rst(Rst),
        .Clk(Clk),
        .CE(CE),
        .ALU_Op(ALU_Op),
        .WE_PSW(WE_PSW),
        .DI(DI),
        .KI(KI),
        .DO(DO),
        .Z_Tst(Z_Tst),
        .g(g),
        .W(W),
        .Z(Z),
        .DC(DC),
        .C(C)
    );

    // Clock generation
    initial begin
        Clk = 0;
        forever #(CLK_PERIOD / 2) Clk = ~Clk;
    end

    // Test procedure
    initial begin
        // Initialize signals
        Rst = 1;
        CE = 0;
        WE_PSW = 0;
        DI = 8'h00;
        KI = 8'h00;
        ALU_Op = 12'h000;

        // Reset the DUT
        #(CLK_PERIOD) Rst = 0;
        #(CLK_PERIOD) Rst = 1;

        // Test scenarios
        test_set_bit_present();
        test_set_bit_absent();
        test_clear_bit_present();
        test_clear_bit_absent();
        test_no_test();

        // End simulation
        $display("PASS: [REQ_ALU_BIT_TEST]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Task to test setting a bit that is present
    task test_set_bit_present();
        begin
            DI = 8'hFF; // All bits set
            ALU_Op = 12'b000000010001; // Tst = 1, Set = 1
            CE = 1;
            #(CLK_PERIOD);
            if (g !== 1'b1) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_BIT_TEST] test_set_bit_present failed"); end

            // Reset for next test
            CE = 0;
            #(CLK_PERIOD);
        end
    endtask

    // Task to test setting a bit that is absent
    task test_set_bit_absent();
        begin
            DI = 8'hFE; // Bit 0 is clear
            ALU_Op = 12'b000000010001; // Tst = 1, Set = 1
            CE = 1;
            #(CLK_PERIOD);
            if (g !== 1'b0) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_BIT_TEST] test_set_bit_absent failed"); end

            // Reset for next test
            CE = 0;
            #(CLK_PERIOD);
        end
    endtask

    // Task to test clearing a bit that is present
    task test_clear_bit_present();
        begin
            DI = 8'hFF; // All bits set
            ALU_Op = 12'b000000010000; // Tst = 1, Set = 0
            CE = 1;
            #(CLK_PERIOD);
            if (g !== 1'b0) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_BIT_TEST] test_clear_bit_present failed"); end

            // Reset for next test
            CE = 0;
            #(CLK_PERIOD);
        end
    endtask

    // Task to test clearing a bit that is absent
    task test_clear_bit_absent();
        begin
            DI = 8'hFE; // Bit 0 is clear
            ALU_Op = 12'b000000010000; // Tst = 1, Set = 0
            CE = 1;
            #(CLK_PERIOD);
            if (g !== 1'b0) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_BIT_TEST] test_clear_bit_absent failed"); end

            // Reset for next test
            CE = 0;
            #(CLK_PERIOD);
        end
    endtask

    // Task to test no testing operation
    task test_no_test();
        begin
            DI = 8'hAA; // Arbitrary value
            ALU_Op = 12'b000000000000; // No test operation
            CE = 1;
            #(CLK_PERIOD);
            if (g !== 1'b0) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_BIT_TEST] test_no_test failed"); end

            // Reset for next test
            CE = 0;
            #(CLK_PERIOD);
        end
    endtask

endmodule

// ===== Requirement Group: REQ_ALU_OUTPUT_SELECTION =====
module tb_REQ_ALU_OUTPUT_SELECTION;
    reg __req_done = 1'b0;

    // Parameters
    localparam CLK_PERIOD = 10; // Clock period in time units

    // DUT Signals
    reg Rst;
    reg Clk;
    reg CE;
    reg [11:0] ALU_Op;
    reg WE_PSW;
    reg [7:0] DI;
    reg [7:0] KI;
    wire [7:0] DO;
    wire Z_Tst;
    wire g;
    reg [7:0] W;
    reg Z;
    reg DC;
    reg C;

    // Instantiate the DUT
    P16C5x_ALU dut (
        .Rst(Rst),
        .Clk(Clk),
        .CE(CE),
        .ALU_Op(ALU_Op),
        .WE_PSW(WE_PSW),
        .DI(DI),
        .KI(KI),
        .DO(DO),
        .Z_Tst(Z_Tst),
        .g(g),
        .W(W),
        .Z(Z),
        .DC(DC),
        .C(C)
    );

    // Clock generation
    initial begin
        Clk = 0;
        forever #(CLK_PERIOD / 2) Clk = ~Clk;
    end

    // Test procedure
    initial begin
        // Initialize signals
        Rst = 1;
        CE = 0;
        WE_PSW = 0;
        DI = 8'h00;
        KI = 8'h00;
        ALU_Op = 12'h000;

        // Reset the DUT
        #(CLK_PERIOD) Rst = 0; // Release reset
        #(CLK_PERIOD) Rst = 1; // Assert reset again

        // Test reset behavior
        #(CLK_PERIOD); // Wait for one clock cycle
        if (DO !== 8'h00) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_OUTPUT_SELECTION] Reset did not clear DO"); end

        // Test addition output
        ALU_Op = 12'h000; // Assume this is the code for addition
        DI = 8'h05;
        KI = 8'h03;
        CE = 1;
        #(CLK_PERIOD); // Wait for one clock cycle
        if (DO !== (DI + KI)) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_OUTPUT_SELECTION] Addition output incorrect"); end

        // Test logical output
        ALU_Op = 12'h001; // Assume this is the code for logical AND
        DI = 8'h0F;
        KI = 8'hF0;
        #(CLK_PERIOD); // Wait for one clock cycle
        if (DO !== (DI & KI)) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_OUTPUT_SELECTION] Logical output incorrect"); end

        // Test shift output
        ALU_Op = 12'h002; // Assume this is the code for shift left
        DI = 8'h01;
        #(CLK_PERIOD); // Wait for one clock cycle
        if (DO !== (DI << 1)) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_OUTPUT_SELECTION] Shift output incorrect"); end

        // Test bit manipulation output
        ALU_Op = 12'h003; // Assume this is the code for bit set
        DI = 8'h00;
        KI = 8'h01; // Set the least significant bit
        #(CLK_PERIOD); // Wait for one clock cycle
        if (DO !== (DI | KI)) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_OUTPUT_SELECTION] Bit manipulation output incorrect"); end

        // If all tests pass
        $display("PASS: [REQ_ALU_OUTPUT_SELECTION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_ALU_W_REGISTER_UPDATE =====
module tb_REQ_ALU_W_REGISTER_UPDATE;
    reg __req_done = 1'b0;

    // Parameters
    localparam CLK_PERIOD = 10; // Clock period in time units

    // DUT Signals
    reg Rst;
    reg Clk;
    reg CE;
    reg [11:0] ALU_Op;
    reg WE_PSW;
    reg [7:0] DI;
    reg [7:0] KI;
    wire [7:0] DO;
    wire Z_Tst;
    wire g;
    wire [7:0] W;
    wire Z;
    wire DC;
    wire C;

    // Instantiate the DUT
    P16C5x_ALU dut (
        .Rst(Rst),
        .Clk(Clk),
        .CE(CE),
        .ALU_Op(ALU_Op),
        .WE_PSW(WE_PSW),
        .DI(DI),
        .KI(KI),
        .DO(DO),
        .Z_Tst(Z_Tst),
        .g(g),
        .W(W),
        .Z(Z),
        .DC(DC),
        .C(C)
    );

    // Clock generation
    initial begin
        Clk = 0;
        forever #(CLK_PERIOD / 2) Clk = ~Clk;
    end

    // Test procedure
    initial begin
        // Initialize signals
        Rst = 1;
        CE = 0;
        ALU_Op = 12'b0;
        WE_PSW = 0;
        DI = 8'b0;
        KI = 8'b0;

        // Wait for a clock cycle
        @(posedge Clk);
        
        // Reset the DUT
        Rst = 1;
        @(posedge Clk);
        Rst = 0;

        // Check W register after reset
        if (W !== 8'b0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] W register not cleared on reset"); end

        // Test case: Write enabled
        CE = 1;
        ALU_Op = 12'b000000000001; // Example operation
        DI = 8'hAA; // Example data input
        WE_PSW = 1; // Enable write to W
        @(posedge Clk); // Wait for clock edge
        
        // Check DO after the clock edge
        if (DO !== DI) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] DO does not match expected input"); end

        // Check W register is updated
        @(posedge Clk); // Wait for next clock edge
        if (W !== DO) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] W register not updated when WE_W is set"); end

        // Update expected value for W
        @(posedge Clk); // Wait for next clock edge
        if (W !== 8'hAA) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] W register not updated correctly after write"); end

        // Test case: Write disabled
        WE_PSW = 0; // Disable write to W
        DI = 8'h55; // Change input data
        @(posedge Clk); // Wait for clock edge
        
        // Check DO after the clock edge
        if (DO !== 8'hAA) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] DO does not match expected input after write disabled"); end

        // Check W register retains its value
        @(posedge Clk); // Wait for next clock edge
        if (W !== 8'hAA) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] W register updated when WE_W is not set"); end

        // Test case: Clock disabled
        CE = 0; // Disable clock enable
        ALU_Op = 12'b000000000010; // Another operation
        WE_PSW = 1; // Enable write to W
        @(posedge Clk); // Wait for clock edge
        
        // Check W register retains its value
        @(posedge Clk); // Wait for next clock edge
        if (W !== 8'hAA) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] W register updated when CE is low"); end

        // End of tests
        $display("PASS: [REQ_ALU_W_REGISTER_UPDATE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_ALU_ZERO_FLAG =====
module tb_REQ_ALU_ZERO_FLAG;
    reg __req_done = 1'b0;

    // Parameters
    localparam CLK_PERIOD = 10; // Clock period in time units

    // DUT signals
    reg Rst;
    reg Clk;
    reg CE;
    reg [11:0] ALU_Op;
    reg WE_PSW;
    reg [7:0] DI;
    reg [7:0] KI;
    wire [7:0] DO;
    wire Z_Tst;
    wire g;
    wire [7:0] W;
    wire Z;
    wire DC;
    wire C;

    // Instantiate the DUT
    P16C5x_ALU dut (
        .Rst(Rst),
        .Clk(Clk),
        .CE(CE),
        .ALU_Op(ALU_Op),
        .WE_PSW(WE_PSW),
        .DI(DI),
        .KI(KI),
        .DO(DO),
        .Z_Tst(Z_Tst),
        .g(g),
        .W(W),
        .Z(Z),
        .DC(DC),
        .C(C)
    );

    // Clock generation
    initial begin
        Clk = 0;
        forever #(CLK_PERIOD / 2) Clk = ~Clk;
    end

    // Task to check Z value
    task check_Z(input logic expected);
        #(CLK_PERIOD); // Wait for output to settle
        if (Z !== expected) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] Z did not match expected value"); end
    endtask

    // Test procedure
    initial begin
        // Initialize signals
        Rst = 1;
        CE = 0;
        WE_PSW = 0;
        ALU_Op = 12'b0;
        DI = 8'b0;
        KI = 8'b0;

        // Reset the DUT
        #(CLK_PERIOD) Rst = 0; // Release reset
        #(CLK_PERIOD) Rst = 1; // Assert reset again

        // Test case: Reset active
        #(CLK_PERIOD);
        check_Z(0); // Check Z is cleared on reset

        // Test case: PSW write enabled
        #(CLK_PERIOD);
        CE = 1;
        WE_PSW = 1;
        ALU_Op = 12'b000000000001; // Example operation
        DI = 8'b00000001; // Non-zero input
        #(CLK_PERIOD); // Wait for clock edge
        check_Z(DO[2]); // Check Z updates correctly with WE_PSW

        // Test case: PSW write disabled
        #(CLK_PERIOD);
        WE_PSW = 0;
        ALU_Op = 12'b000000000010; // Another example operation
        DI = 8'b00000000; // Zero input
        #(CLK_PERIOD); // Wait for clock edge
        check_Z(DO[2]); // Check Z retains value with WE_PSW disabled

        // Test case: Clock disabled
        #(CLK_PERIOD);
        CE = 0; // Disable clock enable
        ALU_Op = 12'b000000000011; // Another operation
        DI = 8'b00000001; // Non-zero input
        #(CLK_PERIOD); // Wait for clock edge
        check_Z(DO[2]); // Check Z does not change when CE is low

        // Test case: Zero test with zero result
        #(CLK_PERIOD);
        CE = 1; // Enable clock
        ALU_Op = 12'b000000000100; // Operation that results in zero
        DI = 8'b00000000; // Zero input
        #(CLK_PERIOD); // Wait for clock edge
        if (Z_Tst !== 1'b1) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] Zero test failed for zero result"); end

        // Test case: Zero test with non-zero result
        #(CLK_PERIOD);
        ALU_Op = 12'b000000000101; // Operation that results in non-zero
        DI = 8'b00000001; // Non-zero input
        #(CLK_PERIOD); // Wait for clock edge
        if (Z_Tst !== 1'b0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] Zero test failed for non-zero result"); end

        // If all tests pass
        $display("PASS: [REQ_ALU_ZERO_FLAG]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_ALU_DIGIT_CARRY_FLAG =====
module tb_REQ_ALU_DIGIT_CARRY_FLAG;
    reg __req_done = 1'b0;

    // Parameters
    localparam CLK_PERIOD = 10; // Clock period in time units

    // DUT Signals
    reg Rst;
    reg Clk;
    reg CE;
    reg [11:0] ALU_Op;
    reg WE_PSW;
    reg [7:0] DI;
    reg [7:0] KI;
    wire [7:0] DO;
    wire Z_Tst;
    wire g;
    wire [7:0] W;
    wire Z;
    wire DC;
    wire C;

    // Instantiate the DUT
    P16C5x_ALU dut (
        .Rst(Rst),
        .Clk(Clk),
        .CE(CE),
        .ALU_Op(ALU_Op),
        .WE_PSW(WE_PSW),
        .DI(DI),
        .KI(KI),
        .DO(DO),
        .Z_Tst(Z_Tst),
        .g(g),
        .W(W),
        .Z(Z),
        .DC(DC),
        .C(C)
    );

    // Clock generation
    initial begin
        Clk = 0;
        forever #(CLK_PERIOD / 2) Clk = ~Clk;
    end

    // Test procedure
    initial begin
        // Initialize signals
        Rst = 1;
        CE = 0;
        ALU_Op = 12'b0;
        WE_PSW = 0;
        DI = 8'b0;
        KI = 8'b0;

        // Reset the DUT
        #(CLK_PERIOD) Rst = 0; // Release reset
        #(CLK_PERIOD) Rst = 1; // Assert reset again

        // Test reset behavior
        if (DC !== 1'b0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] DC should be 0 after reset"); end

        // Test digit carry flag selection
        CE = 1;
        ALU_Op = 12'b000000110000; // Set DC_Sel (ALU_Op[5] & ALU_Op[4]) to 1
        DI = 8'hF0; // Example input
        KI = 8'h0F; // Example immediate value

        // Simulate addition to generate carry
        #(CLK_PERIOD) 
        ALU_Op = 12'b000000000001; // Example ALU operation for addition
        #(CLK_PERIOD) // Wait for the operation to settle

        // Check if DC is set to C3 after addition
        if (DC !== 1'b1) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] DC should be set to C3 after addition with carry"); end

        // Test PSW write enabled
        WE_PSW = 1;
        #(CLK_PERIOD) 
        if (DC !== DO[1]) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] DC should be set to DO[1] when WE_PSW is enabled"); end

        // Test PSW write disabled
        WE_PSW = 0;
        #(CLK_PERIOD) 
        if (DC !== 1'b1) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] DC should retain its value when WE_PSW is disabled"); end

        // Test clock disabled
        CE = 0;
        #(CLK_PERIOD) 
        if (DC !== 1'b1) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] DC should retain its value when CE is low"); end

        // End of tests
        $display("PASS: [REQ_ALU_DIGIT_CARRY_FLAG]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_ALU_CARRY_FLAG =====
module tb_REQ_ALU_CARRY_FLAG;
    reg __req_done = 1'b0;

    // Parameters
    localparam CLK_PERIOD = 10; // Clock period in time units

    // DUT Signals
    reg Rst;
    reg Clk;
    reg CE;
    reg [11:0] ALU_Op;
    reg WE_PSW;
    reg [7:0] DI;
    reg [7:0] KI;
    wire [7:0] DO;
    wire Z_Tst;
    wire g;
    wire [7:0] W;
    wire Z;
    wire DC;
    wire C;

    // Instantiate the DUT
    P16C5x_ALU dut (
        .Rst(Rst),
        .Clk(Clk),
        .CE(CE),
        .ALU_Op(ALU_Op),
        .WE_PSW(WE_PSW),
        .DI(DI),
        .KI(KI),
        .DO(DO),
        .Z_Tst(Z_Tst),
        .g(g),
        .W(W),
        .Z(Z),
        .DC(DC),
        .C(C)
    );

    // Clock generation
    initial begin
        Clk = 0;
        forever #(CLK_PERIOD / 2) Clk = ~Clk;
    end

    // Test procedure
    initial begin
        // Initialize signals
        Rst = 1;
        CE = 0;
        ALU_Op = 12'b0;
        WE_PSW = 0;
        DI = 8'b0;
        KI = 8'b0;

        // Wait for a clock cycle
        @(posedge Clk);
        
        // Test reset_active
        Rst = 1;
        @(posedge Clk);
        Rst = 0;
        @(posedge Clk);
        if (C !== 1'b0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Reset did not clear C"); end

        // Test carry_from_addition
        CE = 1;
        ALU_Op = 12'b000000000001; // Example ALU operation for addition
        DI = 8'b00000001; // Operand 1
        KI = 8'b00000001; // Operand 2
        @(posedge Clk);
        if (C !== 1'b0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Carry not set from addition"); end

        // Test psw_write_enabled
        WE_PSW = 1;
        @(posedge Clk);
        // Check that C holds its value when WE_PSW is enabled
        if (C !== 1'b0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Carry not held when WE_PSW is enabled"); end

        // Test psw_write_disabled
        WE_PSW = 0;
        @(posedge Clk);
        // Check that C still holds its value when WE_PSW is disabled
        if (C !== 1'b0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Carry should hold when WE_PSW is disabled"); end

        // Test clock_disabled
        CE = 0;
        @(posedge Clk);
        // Check that C holds its value when CE is low
        if (C !== 1'b0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Carry should hold when CE is low"); end

        // Test carry_from_shift_right
        CE = 1;
        ALU_Op = 12'b000000000010; // Example ALU operation for shift right
        DI = 8'b00000010; // Operand for shift
        @(posedge Clk);
        if (C !== 1'b0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Carry not set from shift right"); end

        // Test carry_from_shift_left
        ALU_Op = 12'b000000000011; // Example ALU operation for shift left
        DI = 8'b10000000; // Operand for shift (MSB is 1)
        @(posedge Clk);
        if (C !== 1'b1) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Carry not set from shift left"); end

        // End of tests
        $display("PASS: [REQ_ALU_CARRY_FLAG]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module p16c5x_alu_combined_tb;
    tb_REQ_ALU_OPERAND_SELECTION u_REQ_ALU_OPERAND_SELECTION();
    tb_REQ_ALU_ADDITION u_REQ_ALU_ADDITION();
    tb_REQ_ALU_LOGICAL_OPERATIONS u_REQ_ALU_LOGICAL_OPERATIONS();
    tb_REQ_ALU_SHIFT_ROTATE u_REQ_ALU_SHIFT_ROTATE();
    tb_REQ_ALU_BIT_TEST u_REQ_ALU_BIT_TEST();
    tb_REQ_ALU_OUTPUT_SELECTION u_REQ_ALU_OUTPUT_SELECTION();
    tb_REQ_ALU_W_REGISTER_UPDATE u_REQ_ALU_W_REGISTER_UPDATE();
    tb_REQ_ALU_ZERO_FLAG u_REQ_ALU_ZERO_FLAG();
    tb_REQ_ALU_DIGIT_CARRY_FLAG u_REQ_ALU_DIGIT_CARRY_FLAG();
    tb_REQ_ALU_CARRY_FLAG u_REQ_ALU_CARRY_FLAG();

    initial begin
        wait (u_REQ_ALU_OPERAND_SELECTION.__req_done && u_REQ_ALU_ADDITION.__req_done && u_REQ_ALU_LOGICAL_OPERATIONS.__req_done && u_REQ_ALU_SHIFT_ROTATE.__req_done && u_REQ_ALU_BIT_TEST.__req_done && u_REQ_ALU_OUTPUT_SELECTION.__req_done && u_REQ_ALU_W_REGISTER_UPDATE.__req_done && u_REQ_ALU_ZERO_FLAG.__req_done && u_REQ_ALU_DIGIT_CARRY_FLAG.__req_done && u_REQ_ALU_CARRY_FLAG.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
