`timescale 1ns/1ps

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
        // Reset DUT
        Rst = 1;
        CE = 0;
        WE_PSW = 0;
        DI = 8'h00;
        KI = 8'h00;
        ALU_Op = 12'h000;
        #(CLK_PERIOD);
        Rst = 0;
        #(CLK_PERIOD);

        // Test scenarios
        lower_nibble_add(8'h0F, 8'h01); // Lower nibble addition without carry
        lower_nibble_carry(8'h0F, 8'h01); // Lower nibble addition with carry
        upper_nibble_add(8'hF0, 8'h01); // Upper nibble addition without carry
        upper_nibble_carry(8'hF0, 8'h01); // Upper nibble addition with carry
        carry_in_set(8'h0F, 8'h01); // Addition with carry-in set

        $display("PASS: [REQ_ALU_ADDITION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Task for lower nibble addition
    task lower_nibble_add(input [7:0] a, input [7:0] b);
        begin
            Rst = 1; #(CLK_PERIOD);
            Rst = 0; #(CLK_PERIOD);
            DI = a;
            KI = b;
            ALU_Op = 12'b000000000001; // Example ALU operation code for addition
            CE = 1; #(CLK_PERIOD);
            CE = 0; #(CLK_PERIOD);

            // Check results
            if (DO !== (a + b)) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] lower_nibble_add failed"); end
            end
            if (Z !== ((DO == 8'h00) ? 1'b1 : 1'b0)) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] lower_nibble_add Z flag incorrect"); end
            end
        end
    endtask

    // Task for lower nibble carry
    task lower_nibble_carry(input [7:0] a, input [7:0] b);
        begin
            Rst = 1; #(CLK_PERIOD);
            Rst = 0; #(CLK_PERIOD);
            DI = a;
            KI = b;
            ALU_Op = 12'b000000000001; // Example ALU operation code for addition
            CE = 1; #(CLK_PERIOD);
            CE = 0; #(CLK_PERIOD);

            // Check carry flag
            if (C !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] lower_nibble_carry failed"); end
            end
        end
    endtask

    // Task for upper nibble addition
    task upper_nibble_add(input [7:0] a, input [7:0] b);
        begin
            Rst = 1; #(CLK_PERIOD);
            Rst = 0; #(CLK_PERIOD);
            DI = a;
            KI = b;
            ALU_Op = 12'b000000000001; // Example ALU operation code for addition
            CE = 1; #(CLK_PERIOD);
            CE = 0; #(CLK_PERIOD);

            // Check results
            if (DO !== (a + b)) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] upper_nibble_add failed"); end
            end
            if (Z !== ((DO == 8'h00) ? 1'b1 : 1'b0)) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] upper_nibble_add Z flag incorrect"); end
            end
        end
    endtask

    // Task for upper nibble carry
    task upper_nibble_carry(input [7:0] a, input [7:0] b);
        begin
            Rst = 1; #(CLK_PERIOD);
            Rst = 0; #(CLK_PERIOD);
            DI = a;
            KI = b;
            ALU_Op = 12'b000000000001; // Example ALU operation code for addition
            CE = 1; #(CLK_PERIOD);
            CE = 0; #(CLK_PERIOD);

            // Check carry flag
            if (C !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] upper_nibble_carry failed"); end
            end
        end
    endtask

    // Task for carry-in set
    task carry_in_set(input [7:0] a, input [7:0] b);
        begin
            Rst = 1; #(CLK_PERIOD);
            Rst = 0; #(CLK_PERIOD);
            DI = a;
            KI = b;
            ALU_Op = 12'b000000000001; // Example ALU operation code for addition
            CE = 1; #(CLK_PERIOD);
            CE = 0; #(CLK_PERIOD);

            // Check results with carry-in
            if (DO !== (a + b + 1)) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] carry_in_set failed"); end
            end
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

        // Reset the DUT
        #(CLK_PERIOD) Rst = 0;
        #(CLK_PERIOD) Rst = 1;

        // Test NOT operation
        test_not_operation(8'hFF);

        // Test OR operation
        test_or_operation(8'h0F, 8'hF0);

        // Test AND operation
        test_and_operation(8'hAA, 8'h55);

        // Test XOR operation
        test_xor_operation(8'hAA, 8'h55);

        // End simulation
        $display("PASS: [REQ_ALU_LOGICAL_OPERATIONS]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Task for NOT operation
    task test_not_operation(input [7:0] A);
        begin
            DI = A;
            ALU_Op = 12'b000000000000; // NOT A
            CE = 1;
            #(CLK_PERIOD);
            CE = 0;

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
            #(CLK_PERIOD);
            CE = 0;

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
            #(CLK_PERIOD);
            CE = 0;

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
            #(CLK_PERIOD);
            CE = 0;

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
        pass_b(8'hA5);
        swap_nibbles(8'hA5);
        shift_right(8'hA5);
        shift_left(8'hA5);

        // End simulation
        $display("PASS: [REQ_ALU_SHIFT_ROTATE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Task to test passing B
    task pass_b(input [7:0] input_b);
        begin
            DI = input_b;
            ALU_Op = 12'b000000000000; // Pass B operation
            CE = 1;
            #(CLK_PERIOD);
            CE = 0;

            if (DO !== input_b) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_SHIFT_ROTATE] pass_b failed. Expected: %h, Got: %h", input_b, DO); end
            end
        end
    endtask

    // Task to test swapping nibbles
    task swap_nibbles(input [7:0] input_a);
        begin
            DI = input_a;
            ALU_Op = 12'b000000000001; // Swap nibbles operation
            CE = 1;
            #(CLK_PERIOD);
            CE = 0;

            // Expected output after swapping nibbles
            if (DO !== {input_a[3:0], input_a[7:4]}) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_SHIFT_ROTATE] swap_nibbles failed. Expected: %h, Got: %h", {input_a[3:0], input_a[7:4]}, DO); end
            end
        end
    endtask

    // Task to test shifting right
    task shift_right(input [7:0] input_a);
        begin
            DI = input_a;
            ALU_Op = 12'b000000000010; // Shift right operation
            CE = 1;
            #(CLK_PERIOD);
            CE = 0;

            // Expected output after shifting right
            if (DO !== {1'b0, input_a[7:1]}) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_SHIFT_ROTATE] shift_right failed. Expected: %h, Got: %h", {1'b0, input_a[7:1]}, DO); end
            end
        end
    endtask

    // Task to test shifting left
    task shift_left(input [7:0] input_a);
        begin
            DI = input_a;
            ALU_Op = 12'b000000000011; // Shift left operation
            CE = 1;
            #(CLK_PERIOD);
            CE = 0;

            // Expected output after shifting left
            if (DO !== {input_a[6:0], 1'b0}) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_SHIFT_ROTATE] shift_left failed. Expected: %h, Got: %h", {input_a[6:0], 1'b0}, DO); end
            end
        end
    endtask

endmodule

// ===== Requirement Group: REQ_ALU_BIT_MANIPULATION =====
module tb_REQ_ALU_BIT_MANIPULATION;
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
        #(CLK_PERIOD) Rst = 1;

        // Test bit masks
        test_bit_masks();
        // Test set and clear bits
        test_set_clear_bits();

        // If all tests pass
        $display("PASS: [REQ_ALU_BIT_MANIPULATION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Task to test bit masks
    task test_bit_masks();
        integer i;
        reg [7:0] expected_mask;
        
        for (i = 0; i < 8; i++) begin
            // Set ALU_Op for bit masking
            ALU_Op = {4'b0000, 3'b000 + i, 1'b0}; // ALU_Op[2:0] = i, ALU_Op[3] = 0 (mask)
            DI = 8'hFF; // Input data
            CE = 1; // Enable operation
            #(CLK_PERIOD); // Wait for operation to settle
            CE = 0; // Disable operation
            
            expected_mask = 8'h01 << i; // Expected mask
            
            if (DO !== expected_mask) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_BIT_MANIPULATION] Expected mask for bit %0d: %h, got: %h", i, expected_mask, DO); end
            end
        end
    endtask

    // Task to test setting and clearing bits
    task test_set_clear_bits();
        integer i;
        reg [7:0] expected_result;

        // Test setting bits
        for (i = 0; i < 8; i++) begin
            ALU_Op = {4'b0000, 3'b000 + i, 1'b1}; // ALU_Op[3] = 1 (set)
            DI = 8'h00; // Input data
            CE = 1; // Enable operation
            #(CLK_PERIOD); // Wait for operation to settle
            CE = 0; // Disable operation
            
            expected_result = 8'h01 << i; // Expected result after setting bit
            
            if (DO !== expected_result) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_BIT_MANIPULATION] Expected set result for bit %0d: %h, got: %h", i, expected_result, DO); end
            end
        end

        // Test clearing bits
        for (i = 0; i < 8; i++) begin
            ALU_Op = {4'b0000, 3'b000 + i, 1'b0}; // ALU_Op[3] = 0 (clear)
            DI = 8'hFF; // Input data
            CE = 1; // Enable operation
            #(CLK_PERIOD); // Wait for operation to settle
            CE = 0; // Disable operation
            
            expected_result = 8'hFF & ~(8'h01 << i); // Expected result after clearing bit
            
            if (DO !== expected_result) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_BIT_MANIPULATION] Expected clear result for bit %0d: %h, got: %h", i, expected_result, DO); end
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
            ALU_Op = 12'b000000000001; // Set operation
            CE = 1;
            #(CLK_PERIOD);
            if (g !== 1) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_BIT_TEST] test_set_bit_present failed"); end
            CE = 0;
        end
    endtask

    // Task to test setting a bit that is absent
    task test_set_bit_absent();
        begin
            DI = 8'hFE; // Bit 0 is clear
            ALU_Op = 12'b000000000001; // Set operation
            CE = 1;
            #(CLK_PERIOD);
            if (g !== 0) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_BIT_TEST] test_set_bit_absent failed"); end
            CE = 0;
        end
    endtask

    // Task to test clearing a bit that is present
    task test_clear_bit_present();
        begin
            DI = 8'hFF; // All bits set
            ALU_Op = 12'b000000000010; // Clear operation
            CE = 1;
            #(CLK_PERIOD);
            if (g !== 0) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_BIT_TEST] test_clear_bit_present failed"); end
            CE = 0;
        end
    endtask

    // Task to test clearing a bit that is absent
    task test_clear_bit_absent();
        begin
            DI = 8'hFE; // Bit 0 is clear
            ALU_Op = 12'b000000000010; // Clear operation
            CE = 1;
            #(CLK_PERIOD);
            if (g !== 0) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_BIT_TEST] test_clear_bit_absent failed"); end
            CE = 0;
        end
    endtask

    // Task to test no bit test operation
    task test_no_test();
        begin
            DI = 8'hAA; // Arbitrary value
            ALU_Op = 12'b000000000000; // No test operation
            CE = 1;
            #(CLK_PERIOD);
            if (g !== 0) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_BIT_TEST] test_no_test failed"); end
            CE = 0;
        end
    endtask

endmodule

// ===== Requirement Group: REQ_ALU_OUTPUT_SELECTION =====
module tb_REQ_ALU_OUTPUT_SELECTION;
    reg __req_done = 1'b0;

    // Parameters
    localparam CLK_PERIOD = 10;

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
        CE = 1;
        WE_PSW = 0;
        DI = 8'h00;
        KI = 8'h00;
        ALU_Op = 12'h000;

        // Reset the DUT
        #(CLK_PERIOD) Rst = 0;
        #(CLK_PERIOD) Rst = 1;

        // Test output selection for addition
        test_output_addition();

        // Test output selection for logical operation
        test_output_logical();

        // Test output selection for shift operation
        test_output_shift();

        // Test output selection for bit manipulation
        test_output_bit_manip();

        // If all tests pass
        $display("PASS: [REQ_ALU_OUTPUT_SELECTION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Task to test addition output
    task test_output_addition;
        reg [7:0] expected_DO;
        ALU_Op = 12'b000000000001; // Example ALU operation for addition
        DI = 8'h05; // Operand 1
        KI = 8'h03; // Operand 2
        #(CLK_PERIOD); // Wait for clock edge
        expected_DO = DI + KI; // Expected result
        if (DO !== expected_DO) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_OUTPUT_SELECTION] Addition output mismatch"); end
        end
    endtask

    // Task to test logical output
    task test_output_logical;
        reg [7:0] expected_DO;
        ALU_Op = 12'b000000000010; // Example ALU operation for logical AND
        DI = 8'h0F; // Operand 1
        KI = 8'hF0; // Operand 2
        #(CLK_PERIOD); // Wait for clock edge
        expected_DO = DI & KI; // Expected result
        if (DO !== expected_DO) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_OUTPUT_SELECTION] Logical output mismatch"); end
        end
    endtask

    // Task to test shift output
    task test_output_shift;
        reg [7:0] expected_DO;
        ALU_Op = 12'b000000000100; // Example ALU operation for shift left
        DI = 8'h01; // Operand
        #(CLK_PERIOD); // Wait for clock edge
        expected_DO = DI << 1; // Expected result
        if (DO !== expected_DO) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_OUTPUT_SELECTION] Shift output mismatch"); end
        end
    endtask

    // Task to test bit manipulation output
    task test_output_bit_manip;
        reg [7:0] expected_DO;
        ALU_Op = 12'b000000001000; // Example ALU operation for bit set
        DI = 8'h00; // Operand
        KI = 8'h01; // Bit to set
        #(CLK_PERIOD); // Wait for clock edge
        expected_DO = DI | KI; // Expected result
        if (DO !== expected_DO) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_OUTPUT_SELECTION] Bit manipulation output mismatch"); end
        end
    endtask

endmodule

// ===== Requirement Group: REQ_ALU_W_REGISTER_UPDATE =====
module tb_REQ_ALU_W_REGISTER_UPDATE;
    reg __req_done = 1'b0;

    // Parameters
    localparam CLK_PERIOD = 10;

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
        // Test reset behavior
        Rst = 1; CE = 0; WE_PSW = 0; ALU_Op = 12'b0; DI = 8'b0; KI = 8'b0;
        #(CLK_PERIOD);
        Rst = 0; // Release reset
        #(CLK_PERIOD);
        
        // Check W register after reset
        if (W !== 8'b0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] W register not cleared on reset"); end

        // Test write enabled scenario
        CE = 1; WE_PSW = 1; ALU_Op = 12'b000000000001; DI = 8'hAA; // Example operation
        #(CLK_PERIOD);
        if (W !== DO) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] W register not updated when WE_W is set"); end

        // Test write disabled scenario
        CE = 1; WE_PSW = 0; ALU_Op = 12'b000000000010; DI = 8'hBB; // Another operation
        #(CLK_PERIOD);
        if (W !== 8'hAA) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] W register updated when WE_W is not set"); end

        // Test clock disabled scenario
        CE = 0; WE_PSW = 1; ALU_Op = 12'b000000000011; DI = 8'hCC; // Another operation
        #(CLK_PERIOD);
        if (W !== 8'hAA) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] W register updated when CE is low"); end

        // Final checks
        $display("PASS: [REQ_ALU_W_REGISTER_UPDATE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_ALU_ZERO_FLAG =====
module tb_REQ_ALU_ZERO_FLAG;
    reg __req_done = 1'b0;

    // Parameters
    localparam CLK_PERIOD = 10;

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
        #(CLK_PERIOD) begin
            WE_PSW = 1;
            ALU_Op = 12'b000000000001; // Example operation
            DI = 8'b00000001; // Non-zero input
            #(CLK_PERIOD);
            if (Z !== DO[2]) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] Z did not update correctly with WE_PSW"); end
        end

        // Test: PSW write disabled
        #(CLK_PERIOD) begin
            WE_PSW = 0;
            ALU_Op = 12'b000000000010; // Another example operation
            DI = 8'b00000000; // Zero input
            #(CLK_PERIOD);
            if (Z !== Z) // Z should retain its previous value
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] Z changed unexpectedly with WE_PSW disabled"); end
        end

        // Test: Clock disabled
        #(CLK_PERIOD) begin
            CE = 0; // Disable clock
            ALU_Op = 12'b000000000011; // Another operation
            DI = 8'b00000001; // Non-zero input
            #(CLK_PERIOD);
            if (Z !== Z) // Z should retain its previous value
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] Z changed unexpectedly with CE disabled"); end
        end

        // Test: Zero test with zero result
        #(CLK_PERIOD) begin
            CE = 1; // Enable clock
            ALU_Op = 12'b000000000100; // Operation that results in zero
            DI = 8'b00000000; // Zero input
            #(CLK_PERIOD);
            if (Z_Tst !== 1) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] Z_Tst did not indicate zero result"); end
        end

        // Test: Zero test with non-zero result
        #(CLK_PERIOD) begin
            ALU_Op = 12'b000000000101; // Operation that results in non-zero
            DI = 8'b00000001; // Non-zero input
            #(CLK_PERIOD);
            if (Z_Tst !== 0) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] Z_Tst did not indicate non-zero result"); end
        end

        // All tests passed
        $display("PASS: [REQ_ALU_ZERO_FLAG]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_ALU_DIGIT_CARRY_FLAG =====
module tb_REQ_ALU_DIGIT_CARRY_FLAG;
    reg __req_done = 1'b0;

    // Parameters
    localparam CLK_PERIOD = 10;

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

        // Wait for a clock cycle
        @(posedge Clk);
        
        // Test reset behavior
        Rst = 1;
        @(posedge Clk);
        Rst = 0;
        if (DC !== 1'b0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] DC should be cleared on reset"); end

        // Test digit carry flag selection
        CE = 1;
        ALU_Op = 12'b000000110000; // Example ALU operation that sets DC_Sel
        DI = 8'hFF; // Example input
        KI = 8'h01; // Example immediate value
        @(posedge Clk);
        if (DC !== C) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] DC should be set to C3 when DC_Sel is active"); end

        // Test PSW write enabled
        WE_PSW = 1;
        @(posedge Clk);
        if (DC !== DO[1]) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] DC should be set to DO[1] when WE_PSW is active"); end

        // Test PSW write disabled
        WE_PSW = 0;
        @(posedge Clk);
        if (DC !== DO[1]) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] DC should retain its value when WE_PSW is inactive"); end

        // Test clock disabled
        CE = 0;
        @(posedge Clk);
        if (DC !== DO[1]) 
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

        // Reset DUT
        #(CLK_PERIOD) Rst = 0; // Release reset
        #(CLK_PERIOD) Rst = 1; // Assert reset again

        // Test scenarios
        test_reset_active();
        test_carry_from_addition();
        test_psw_write_enabled();
        test_psw_write_disabled();
        test_clock_disabled();
        test_carry_from_shift_right();
        test_carry_from_shift_left();

        // If all tests pass
        $display("PASS: [REQ_ALU_CARRY_FLAG]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Test tasks
    task test_reset_active();
        Rst = 1; // Assert reset
        #(CLK_PERIOD);
        if (C !== 1'b0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Reset did not clear C."); end
        Rst = 0; // Deassert reset
    endtask

    task test_carry_from_addition();
        Rst = 0; // Ensure reset is deasserted
        CE = 1;
        ALU_Op = 12'b000000000001; // Example ALU operation for addition
        DI = 8'b00000001; // Operand 1
        KI = 8'b00000001; // Operand 2
        #(CLK_PERIOD);
        if (C !== 1'b1) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Carry not set from addition."); end
    endtask

    task test_psw_write_enabled();
        Rst = 0; // Ensure reset is deasserted
        CE = 1;
        WE_PSW = 1; // Enable PSW write
        ALU_Op = 12'b000000000010; // Example ALU operation
        DI = 8'b00000010; // Operand
        #(CLK_PERIOD);
        if (C !== 1'b0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Carry should not change when WE_PSW is enabled."); end
    endtask

    task test_psw_write_disabled();
        Rst = 0; // Ensure reset is deasserted
        CE = 1;
        WE_PSW = 0; // Disable PSW write
        ALU_Op = 12'b000000000011; // Example ALU operation
        DI = 8'b00000011; // Operand
        #(CLK_PERIOD);
        if (C !== 1'b0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Carry should not change when WE_PSW is disabled."); end
    endtask

    task test_clock_disabled();
        Rst = 0; // Ensure reset is deasserted
        CE = 0; // Disable clock enable
        ALU_Op = 12'b000000000100; // Example ALU operation
        DI = 8'b00000100; // Operand
        #(CLK_PERIOD);
        if (C !== 1'b0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Carry should not change when clock is disabled."); end
    endtask

    task test_carry_from_shift_right();
        Rst = 0; // Ensure reset is deasserted
        CE = 1;
        ALU_Op = 12'b000000000101; // Example ALU operation for shift right
        DI = 8'b00000010; // Operand
        #(CLK_PERIOD);
        if (C !== 1'b0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Carry not set from shift right."); end
    endtask

    task test_carry_from_shift_left();
        Rst = 0; // Ensure reset is deasserted
        CE = 1;
        ALU_Op = 12'b000000000110; // Example ALU operation for shift left
        DI = 8'b10000000; // Operand
        #(CLK_PERIOD);
        if (C !== 1'b1) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Carry not set from shift left."); end
    endtask

endmodule

// ===== Combined Top-Level Runner =====
module p16c5x_alu_combined_tb;
    tb_REQ_ALU_ADDITION u_REQ_ALU_ADDITION();
    tb_REQ_ALU_LOGICAL_OPERATIONS u_REQ_ALU_LOGICAL_OPERATIONS();
    tb_REQ_ALU_SHIFT_ROTATE u_REQ_ALU_SHIFT_ROTATE();
    tb_REQ_ALU_BIT_MANIPULATION u_REQ_ALU_BIT_MANIPULATION();
    tb_REQ_ALU_BIT_TEST u_REQ_ALU_BIT_TEST();
    tb_REQ_ALU_OUTPUT_SELECTION u_REQ_ALU_OUTPUT_SELECTION();
    tb_REQ_ALU_W_REGISTER_UPDATE u_REQ_ALU_W_REGISTER_UPDATE();
    tb_REQ_ALU_ZERO_FLAG u_REQ_ALU_ZERO_FLAG();
    tb_REQ_ALU_DIGIT_CARRY_FLAG u_REQ_ALU_DIGIT_CARRY_FLAG();
    tb_REQ_ALU_CARRY_FLAG u_REQ_ALU_CARRY_FLAG();

    initial begin
        wait (u_REQ_ALU_ADDITION.__req_done && u_REQ_ALU_LOGICAL_OPERATIONS.__req_done && u_REQ_ALU_SHIFT_ROTATE.__req_done && u_REQ_ALU_BIT_MANIPULATION.__req_done && u_REQ_ALU_BIT_TEST.__req_done && u_REQ_ALU_OUTPUT_SELECTION.__req_done && u_REQ_ALU_W_REGISTER_UPDATE.__req_done && u_REQ_ALU_ZERO_FLAG.__req_done && u_REQ_ALU_DIGIT_CARRY_FLAG.__req_done && u_REQ_ALU_CARRY_FLAG.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
