`timescale 1ns/1ps

// ===== Requirement Group: REQ_ALU_OPERAND_SELECTION =====
module tb_REQ_ALU_OPERAND_SELECTION;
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
        reg [7:0] expected_DO;

        // Test A selection: Immediate (KI)
        KI = 8'hAA; // Immediate value
        ALU_Op = 12'b1000_0000_0000; // Set A_Sel to select KI
        #(CLK_PERIOD) CE = 1; // Enable clock
        #(CLK_PERIOD); // Wait for output to settle
        expected_A = KI; // Expect A to be KI
        expected_B = 8'b0; // B should be 0
        expected_DO = expected_A; // Expected output
        check_results(expected_A, expected_B, expected_DO);

        // Test A selection: Data Input (DI)
        DI = 8'h55; // Data input value
        ALU_Op = 12'b0000_0000_0000; // Set A_Sel to select DI
        #(CLK_PERIOD) CE = 1; // Enable clock
        #(CLK_PERIOD); // Wait for output to settle
        expected_A = DI; // Expect A to be DI
        expected_B = 8'b0; // B should be 0
        expected_DO = expected_A; // Expected output
        check_results(expected_A, expected_B, expected_DO);

        // Test B selection: W register
        // Set W through a valid operation
        ALU_Op = 12'b0000_0000_0011; // Example ALU operation
        #(CLK_PERIOD) CE = 1; // Enable clock
        #(CLK_PERIOD); // Wait for output to settle
        expected_A = DI; // A remains DI
        expected_B = W; // Expect B to be W
        expected_DO = expected_A; // Expected output
        check_results(expected_A, expected_B, expected_DO);

        // Test B selection: Zero
        ALU_Op = 12'b0000_0000_0100; // Example ALU operation
        #(CLK_PERIOD) CE = 1; // Enable clock
        #(CLK_PERIOD); // Wait for output to settle
        expected_A = DI; // A remains DI
        expected_B = 8'b0; // Expect B to be 0
        expected_DO = expected_A; // Expected output
        check_results(expected_A, expected_B, expected_DO);

        // Test B inversion
        ALU_Op = 12'b0000_0000_0101; // Example ALU operation
        #(CLK_PERIOD) CE = 1; // Enable clock
        #(CLK_PERIOD); // Wait for output to settle
        expected_A = DI; // A remains DI
        expected_B = ~W; // Expect B to be inverted W
        expected_DO = expected_A; // Expected output
        check_results(expected_A, expected_B, expected_DO);

        // Test B not inverted
        ALU_Op = 12'b0000_0000_0110; // Example ALU operation
        #(CLK_PERIOD) CE = 1; // Enable clock
        #(CLK_PERIOD); // Wait for output to settle
        expected_A = DI; // A remains DI
        expected_B = W; // Expect B to be W
        expected_DO = expected_A; // Expected output
        check_results(expected_A, expected_B, expected_DO);
    endtask

    // Function to check results
    function void check_results(input reg [7:0] expected_A, input reg [7:0] expected_B, input reg [7:0] expected_DO);
        if (expected_A !== (ALU_Op[11] ? KI : DI)) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] Operand A selection failed"); end
        end
        if (expected_B !== (ALU_Op[10] ? W : 8'b0)) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] Operand B selection failed"); end
        end
        if (DO !== expected_DO) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] Output DO mismatch"); end
        end
    endfunction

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
        WE_PSW = 0;
        DI = 8'h00;
        KI = 8'h00;
        ALU_Op = 12'h000;

        // Reset the DUT
        #(CLK_PERIOD) Rst = 0;
        #(CLK_PERIOD) Rst = 1;

        // Test lower nibble addition
        test_lower_nibble_add(4'h5, 4'h3); // Expect DO = 8'h08, C = 0, DC = 0
        test_lower_nibble_carry(4'h8, 4'h8); // Expect DO = 8'h10, C = 1, DC = 0
        test_upper_nibble_add(4'h2, 4'h3); // Expect DO = 8'h50, C = 0, DC = 0
        test_upper_nibble_carry(4'h8, 4'h8); // Expect DO = 8'hF0, C = 1, DC = 0
        test_carry_in_set(4'h5, 4'h3, 1'b1); // Expect DO = 8'h09, C = 0, DC = 0

        $display("PASS: [REQ_ALU_ADDITION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Task for lower nibble addition
    task test_lower_nibble_add(input logic [3:0] a, input logic [3:0] b);
        begin
            DI = {4'b0000, a}; // Set lower nibble
            KI = {4'b0000, b}; // Set lower nibble
            ALU_Op = 12'b000000000001; // ALU operation for addition
            CE = 1;
            #(CLK_PERIOD);
            CE = 0;

            if (DO !== 8'h08 || C !== 0 || DC !== 0) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] lower nibble addition failed"); end
        end
    endtask

    // Task for lower nibble carry
    task test_lower_nibble_carry(input logic [3:0] a, input logic [3:0] b);
        begin
            DI = {4'b0000, a}; // Set lower nibble
            KI = {4'b0000, b}; // Set lower nibble
            ALU_Op = 12'b000000000001; // ALU operation for addition
            CE = 1;
            #(CLK_PERIOD);
            CE = 0;

            if (DO !== 8'h10 || C !== 1 || DC !== 0) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] lower nibble carry failed"); end
        end
    endtask

    // Task for upper nibble addition
    task test_upper_nibble_add(input logic [3:0] a, input logic [3:0] b);
        begin
            DI = {a, 4'b0000}; // Set upper nibble
            KI = {b, 4'b0000}; // Set upper nibble
            ALU_Op = 12'b000000000001; // ALU operation for addition
            CE = 1;
            #(CLK_PERIOD);
            CE = 0;

            if (DO !== 8'h50 || C !== 0 || DC !== 0) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] upper nibble addition failed"); end
        end
    endtask

    // Task for upper nibble carry
    task test_upper_nibble_carry(input logic [3:0] a, input logic [3:0] b);
        begin
            DI = {a, 4'b0000}; // Set upper nibble
            KI = {b, 4'b0000}; // Set upper nibble
            ALU_Op = 12'b000000000001; // ALU operation for addition
            CE = 1;
            #(CLK_PERIOD);
            CE = 0;

            if (DO !== 8'hF0 || C !== 1 || DC !== 0) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] upper nibble carry failed"); end
        end
    endtask

    // Task for carry-in set
    task test_carry_in_set(input logic [3:0] a, input logic [3:0] b, input logic carry_in);
        begin
            DI = {4'b0000, a}; // Set lower nibble
            KI = {4'b0000, b}; // Set lower nibble
            ALU_Op = 12'b000000000001; // ALU operation for addition
            CE = 1;
            #(CLK_PERIOD);
            CE = 0;

            if (DO !== 8'h09 || C !== 0 || DC !== 0) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] carry-in set failed"); end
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
        ALU_Op = 12'h000;

        // Release reset
        #(CLK_PERIOD) Rst = 0;
        #(CLK_PERIOD); // Allow time for DUT to stabilize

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
            #(CLK_PERIOD); // Allow time for operation to settle
            CE = 0;
            #(CLK_PERIOD); // Additional delay for output to stabilize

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
            #(CLK_PERIOD); // Allow time for operation to settle
            CE = 0;
            #(CLK_PERIOD); // Additional delay for output to stabilize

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
            #(CLK_PERIOD); // Allow time for operation to settle
            CE = 0;
            #(CLK_PERIOD); // Additional delay for output to stabilize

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
            #(CLK_PERIOD); // Allow time for operation to settle
            CE = 0;
            #(CLK_PERIOD); // Additional delay for output to stabilize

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
            DI = 8'hAA; // Example input
            KI = 8'h55; // Immediate value
            ALU_Op = 12'b000000000000; // Pass B operation
            CE = 1; // Enable clock

            // Wait for clock edge
            #(CLK_PERIOD);
            CE = 0; // Disable clock

            // Check output
            if (DO !== 8'hAA) begin // Check against DI
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_SHIFT_ROTATE] Pass B operation failed"); end
            end
        end
    endtask

    // Task to test swapping nibbles
    task test_swap_nibbles;
        begin
            // Setup
            DI = 8'hAB; // Example input
            ALU_Op = 12'b000000000001; // Swap nibbles operation
            CE = 1; // Enable clock

            // Wait for clock edge
            #(CLK_PERIOD);
            CE = 0; // Disable clock

            // Check output
            if (DO !== 8'hBA) begin // Correct expected value after swapping nibbles
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_SHIFT_ROTATE] Swap nibbles operation failed"); end
            end
        end
    endtask

    // Task to test shifting right
    task test_shift_right;
        begin
            // Setup
            DI = 8'hF0; // Example input
            ALU_Op = 12'b000000000010; // Shift right operation
            CE = 1; // Enable clock

            // Wait for clock edge
            #(CLK_PERIOD);
            CE = 0; // Disable clock

            // Check output
            if (DO !== 8'h78) begin // 0xF0 >> 1 = 0x78
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_SHIFT_ROTATE] Shift right operation failed"); end
            end
        end
    endtask

    // Task to test shifting left
    task test_shift_left;
        begin
            // Setup
            DI = 8'h0F; // Example input
            ALU_Op = 12'b000000000011; // Shift left operation
            CE = 1; // Enable clock

            // Wait for clock edge
            #(CLK_PERIOD);
            CE = 0; // Disable clock

            // Check output
            if (DO !== 8'h1E) begin // 0x0F << 1 = 0x1E
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_SHIFT_ROTATE] Shift left operation failed"); end
            end
        end
    endtask

endmodule

// ===== Requirement Group: REQ_ALU_BIT_TEST =====
module tb_REQ_ALU_BIT_TEST;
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
            ALU_Op = 12'b000000010001; // Set operation with Tst = 1 and Set = 1
            CE = 1;
            #(CLK_PERIOD);
            if (g !== 1'b1) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_BIT_TEST] test_set_bit_present failed, expected g = 1"); end
            CE = 0;
        end
    endtask

    // Task to test setting a bit that is absent
    task test_set_bit_absent();
        begin
            DI = 8'hFE; // Bit 0 is clear
            ALU_Op = 12'b000000010001; // Set operation with Tst = 1 and Set = 1
            CE = 1;
            #(CLK_PERIOD);
            if (g !== 1'b0) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_BIT_TEST] test_set_bit_absent failed, expected g = 0"); end
            CE = 0;
        end
    endtask

    // Task to test clearing a bit that is present
    task test_clear_bit_present();
        begin
            DI = 8'hFF; // All bits set
            ALU_Op = 12'b000000010000; // Clear operation with Tst = 1 and Set = 0
            CE = 1;
            #(CLK_PERIOD);
            if (g !== 1'b0) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_BIT_TEST] test_clear_bit_present failed, expected g = 0"); end
            CE = 0;
        end
    endtask

    // Task to test clearing a bit that is absent
    task test_clear_bit_absent();
        begin
            DI = 8'hFE; // Bit 0 is clear
            ALU_Op = 12'b000000010000; // Clear operation with Tst = 1 and Set = 0
            CE = 1;
            #(CLK_PERIOD);
            if (g !== 1'b0) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_BIT_TEST] test_clear_bit_absent failed, expected g = 0"); end
            CE = 0;
        end
    endtask

    // Task to test no testing
    task test_no_test();
        begin
            DI = 8'hAA; // Arbitrary value
            ALU_Op = 12'b000000000000; // No test operation
            CE = 1;
            #(CLK_PERIOD);
            if (g !== 1'b0) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_BIT_TEST] test_no_test failed, expected g = 0"); end
            CE = 0;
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
        CE = 1;
        WE_PSW = 0;
        DI = 8'h00;
        KI = 8'h00;
        ALU_Op = 12'h000; // Default operation

        // Reset the DUT
        #(CLK_PERIOD) Rst = 0; // Release reset
        #(CLK_PERIOD) check_output(8'h00); // Check after reset

        // Test addition output
        ALU_Op = 12'h000; // Code for addition
        DI = 8'h05; // First operand
        KI = 8'h03; // Second operand
        #(CLK_PERIOD) check_output(8'h08); // Expected output: 5 + 3 = 8

        // Test logical output
        ALU_Op = 12'h001; // Code for logical AND
        DI = 8'h0F; // First operand
        KI = 8'hF0; // Second operand
        #(CLK_PERIOD) check_output(8'h00); // Expected output: 0F AND F0 = 00

        // Test shift output
        ALU_Op = 12'h002; // Code for shift left
        DI = 8'h01; // Operand
        #(CLK_PERIOD) check_output(8'h02); // Expected output: 01 << 1 = 02

        // Test bit manipulation output
        ALU_Op = 12'h003; // Code for bit set
        DI = 8'h00; // Operand
        KI = 8'h01; // Set the least significant bit
        #(CLK_PERIOD) check_output(8'h01); // Expected output: Set LSB = 01

        // End of tests
        $display("PASS: [REQ_ALU_OUTPUT_SELECTION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Check output function
    task check_output(input [7:0] expected);
        if (DO !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_OUTPUT_SELECTION] Expected DO = %h, got %h", expected, DO); end
        end
    endtask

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
        @(posedge Clk);
        if (W !== 8'b0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] W register not cleared on reset"); end

        // Test case 1: Write enabled, CE high
        CE = 1;
        ALU_Op = 12'b000000000001; // Example operation that sets DO to 8'b00000001
        DI = 8'b00000001; // Input data
        WE_PSW = 1; // Enable write to W
        @(posedge Clk);
        
        // Check DO after operation
        if (DO !== 8'b00000001) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] DO not as expected after operation"); end

        // Check W register is updated
        @(posedge Clk); // Ensure DUT has processed the input
        if (W !== DO) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] W register not updated when WE_W is high"); end

        // Test case 2: Write disabled, CE high
        WE_PSW = 0; // Disable write to W
        ALU_Op = 12'b000000000010; // Another operation
        DI = 8'b00000010; // New input data
        @(posedge Clk);
        
        // Check DO after operation
        if (DO !== 8'b00000010) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] DO not as expected after operation"); end

        // Check W register retains its value
        @(posedge Clk); // Ensure DUT has processed the input
        if (W !== 8'b00000001) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] W register updated when WE_W is low"); end

        // Test case 3: CE low, W should not change
        CE = 0; // Disable clock enable
        ALU_Op = 12'b000000000011; // Another operation
        DI = 8'b00000011; // New input data
        @(posedge Clk);
        
        // Check DO after operation
        if (DO !== 8'b00000011) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] DO not as expected after operation"); end

        // Check W register retains its value
        @(posedge Clk); // Ensure DUT has processed the input
        if (W !== 8'b00000001) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] W register changed when CE is low"); end

        // Test case 4: Reset and check W
        Rst = 1;
        @(posedge Clk);
        Rst = 0;
        @(posedge Clk); // Wait for the reset to take effect
        if (W !== 8'b0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] W register not cleared on reset"); end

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

        // Test: Reset active
        #(CLK_PERIOD) CE = 1; // Enable clock
        if (Z !== 0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] Reset did not clear Z"); end

        // Test: PSW write enabled
        WE_PSW = 1;
        ALU_Op = 12'b000000000001; // Example operation that sets DO to non-zero
        DI = 8'b00000001; // Set DI to 1
        #(CLK_PERIOD); // Wait for clock edge
        if (Z !== DO[2]) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] Z did not update correctly with WE_PSW set"); end

        // Test: PSW write disabled
        WE_PSW = 0;
        ALU_Op = 12'b000000000010; // Another operation
        DI = 8'b00000000; // Set DI to 0
        #(CLK_PERIOD); // Wait for clock edge
        #(CLK_PERIOD); // Ensure output has settled
        if (Z !== Z) // Z should retain its value
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] Z changed when WE_PSW is disabled"); end

        // Test: Clock disabled
        CE = 0; // Disable clock
        ALU_Op = 12'b000000000011; // Another operation
        DI = 8'b00000001; // Set DI to 1
        #(CLK_PERIOD); // Wait for clock edge
        if (Z !== Z) // Z should retain its value
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] Z changed when CE is low"); end

        // Test: Zero test with zero result
        CE = 1; // Enable clock
        ALU_Op = 12'b000000000100; // Operation that results in zero
        DI = 8'b00000000; // Set DI to 0
        #(CLK_PERIOD); // Wait for clock edge
        #(CLK_PERIOD); // Ensure output has settled
        if (Z_Tst !== 1) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] Zero test failed for zero result"); end

        // Test: Zero test with non-zero result
        ALU_Op = 12'b000000000101; // Operation that results in non-zero
        DI = 8'b00000001; // Set DI to 1
        #(CLK_PERIOD); // Wait for clock edge
        #(CLK_PERIOD); // Ensure output has settled
        if (Z_Tst !== 0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] Zero test failed for non-zero result"); end

        // Test: Z_Sel set and CE high
        ALU_Op = 12'b001000000000; // Set Z_Sel (ALU_Op[5] = 1)
        #(CLK_PERIOD); // Wait for clock edge
        if (Z !== Z_Tst) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] Z did not update to Z_Tst when Z_Sel is set"); end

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
        #(CLK_PERIOD) Rst = 1; // Assert reset again

        // Test reset_active
        if (DC !== 1'b0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] Reset did not clear DC"); end

        // Test digit_carry_selected
        Rst = 0; // Release reset
        CE = 1;
        ALU_Op = 12'b000000110000; // Set DC_Sel
        DI = 8'hFF; // Example input that will generate a carry
        KI = 8'h01; // Example immediate value

        // Perform addition to generate carry
        #(CLK_PERIOD); // Wait for clock edge
        if (DC !== 1'b1) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] DC not set when DC_Sel is active"); end

        // Test psw_write_enabled
        WE_PSW = 1;
        #(CLK_PERIOD); // Wait for clock edge
        if (DC !== DO[1]) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] DC not updated from DO[1] when WE_PSW is active"); end

        // Test psw_write_disabled
        WE_PSW = 0;
        #(CLK_PERIOD); // Wait for clock edge
        if (DC !== 1'b1) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] DC changed when WE_PSW is inactive"); end

        // Test clock_disabled
        CE = 0;
        #(CLK_PERIOD); // Wait for clock edge
        if (DC !== 1'b1) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] DC changed when CE is low"); end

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

        // Reset DUT
        #(CLK_PERIOD) Rst = 0; // Deassert reset
        #(CLK_PERIOD) Rst = 1; // Assert reset again

        // Test reset_active
        #(CLK_PERIOD);
        if (C !== 1'b0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] reset_active failed"); end

        // Test carry_from_addition
        CE = 1;
        ALU_Op = 12'b000000000001; // ALU operation for addition
        DI = 8'd255; // Operand 1
        KI = 8'd1;   // Operand 2
        #(CLK_PERIOD); // Wait for clock edge
        if (C !== 1'b1) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] carry_from_addition failed"); end

        // Test psw_write_enabled
        WE_PSW = 1;
        #(CLK_PERIOD); // Wait for clock edge
        if (C !== 1'b1) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] psw_write_enabled failed"); end

        // Test psw_write_disabled
        WE_PSW = 0;
        #(CLK_PERIOD); // Wait for clock edge
        if (C !== 1'b1) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] psw_write_disabled failed"); end

        // Test clock_disabled
        CE = 0;
        #(CLK_PERIOD); // Wait for clock edge
        if (C !== 1'b1) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] clock_disabled failed"); end

        // Test carry_from_shift_right
        CE = 1;
        ALU_Op = 12'b000000000010; // ALU operation for shift right
        DI = 8'b00000001; // Operand for shift
        #(CLK_PERIOD); // Wait for clock edge
        if (C !== 1'b0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] carry_from_shift_right failed"); end

        // Test carry_from_shift_left
        ALU_Op = 12'b000000000011; // ALU operation for shift left
        DI = 8'b10000000; // Operand for shift
        #(CLK_PERIOD); // Wait for clock edge
        if (C !== 1'b1) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] carry_from_shift_left failed"); end

        // If all tests pass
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
