module tb_REQ_ALU_LOGICAL_OPERATIONS;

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
        $finish;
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
                $fatal(1, "FAIL: [REQ_ALU_LOGICAL_OPERATIONS] NOT operation failed. Expected: %h, Got: %h", ~A, DO);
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
                $fatal(1, "FAIL: [REQ_ALU_LOGICAL_OPERATIONS] OR operation failed. Expected: %h, Got: %h", (A | B), DO);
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
                $fatal(1, "FAIL: [REQ_ALU_LOGICAL_OPERATIONS] AND operation failed. Expected: %h, Got: %h", (A & B), DO);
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
                $fatal(1, "FAIL: [REQ_ALU_LOGICAL_OPERATIONS] XOR operation failed. Expected: %h, Got: %h", (A ^ B), DO);
            end
        end
    endtask

endmodule
