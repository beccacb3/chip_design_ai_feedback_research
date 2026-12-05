module tb_REQ_ALU_SHIFT_ROTATE;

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
        $finish;
    end

    // Task to reset DUT
    task reset_dut();
        begin
            Rst = 1;
            #(CLK_PERIOD);
            Rst = 0;
            #(CLK_PERIOD); // Allow time for reset to take effect
        end
    endtask

    // Task to test passing B
    task pass_b(input [7:0] input_b);
        begin
            reset_dut(); // Reset DUT before each test
            DI = input_b;
            ALU_Op = 12'b000000000000; // Pass B operation
            CE = 1;
            #(CLK_PERIOD);
            CE = 0;

            if (DO !== input_b) begin
                $fatal(1, "FAIL: [REQ_ALU_SHIFT_ROTATE] pass_b failed. Expected: %h, Got: %h", input_b, DO);
            end
        end
    endtask

    // Task to test swapping nibbles
    task swap_nibbles(input [7:0] input_a);
        begin
            reset_dut(); // Reset DUT before each test
            DI = input_a;
            ALU_Op = 12'b000000000001; // Swap nibbles operation
            CE = 1;
            #(CLK_PERIOD);
            CE = 0;

            // Expected output after swapping nibbles
            if (DO !== {input_a[3:0], input_a[7:4]}) begin
                $fatal(1, "FAIL: [REQ_ALU_SHIFT_ROTATE] swap_nibbles failed. Expected: %h, Got: %h", {input_a[3:0], input_a[7:4]}, DO);
            end
        end
    endtask

    // Task to test shifting right
    task shift_right(input [7:0] input_a);
        begin
            reset_dut(); // Reset DUT before each test
            DI = input_a;
            ALU_Op = 12'b000000000010; // Shift right operation
            CE = 1;
            #(CLK_PERIOD);
            CE = 0;

            // Expected output after shifting right
            if (DO !== {1'b0, input_a[7:1]}) begin
                $fatal(1, "FAIL: [REQ_ALU_SHIFT_ROTATE] shift_right failed. Expected: %h, Got: %h", {1'b0, input_a[7:1]}, DO);
            end
        end
    endtask

    // Task to test shifting left
    task shift_left(input [7:0] input_a);
        begin
            reset_dut(); // Reset DUT before each test
            DI = input_a;
            ALU_Op = 12'b000000000011; // Shift left operation
            CE = 1;
            #(CLK_PERIOD);
            CE = 0;

            // Expected output after shifting left
            if (DO !== {input_a[6:0], 1'b0}) begin
                $fatal(1, "FAIL: [REQ_ALU_SHIFT_ROTATE] shift_left failed. Expected: %h, Got: %h", {input_a[6:0], 1'b0}, DO);
            end
        end
    endtask

endmodule
