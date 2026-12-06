module tb_REQ_ALU_SHIFT_ROTATE;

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
        $finish;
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
                $fatal(1, "FAIL: [REQ_ALU_SHIFT_ROTATE] Pass B operation failed. Expected: %h, Got: %h", DI, DO);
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
                $fatal(1, "FAIL: [REQ_ALU_SHIFT_ROTATE] Swap nibbles operation failed. Expected: %h, Got: %h", 8'hBA, DO);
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
                $fatal(1, "FAIL: [REQ_ALU_SHIFT_ROTATE] Shift right operation failed. Expected: %h, Got: %h", 8'h78, DO);
            end
            // Check carry flag
            if (C !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_ALU_SHIFT_ROTATE] Shift right carry flag failed. Expected: 1, Got: %b", C);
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
                $fatal(1, "FAIL: [REQ_ALU_SHIFT_ROTATE] Shift left operation failed. Expected: %h, Got: %h", 8'h1E, DO);
            end
            // Check carry flag
            if (C !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_ALU_SHIFT_ROTATE] Shift left carry flag failed. Expected: 0, Got: %b", C);
            end
        end
    endtask

endmodule
