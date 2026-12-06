module tb_REQ_ALU_BIT_TEST;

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
        $finish;
    end

    // Task to test setting a bit that is present
    task test_set_bit_present();
        begin
            DI = 8'hFF; // All bits set
            ALU_Op = 12'b000000010001; // Set operation with Tst = 1, Set = 1
            CE = 1;
            #(CLK_PERIOD);
            if (g !== 1'b1) 
                $fatal(1, "FAIL: [REQ_ALU_BIT_TEST] test_set_bit_present failed");

            // Reset for next test
            CE = 0;
            #(CLK_PERIOD);
        end
    endtask

    // Task to test setting a bit that is absent
    task test_set_bit_absent();
        begin
            DI = 8'hFE; // Bit 0 is clear
            ALU_Op = 12'b000000010001; // Set operation with Tst = 1, Set = 1
            CE = 1;
            #(CLK_PERIOD);
            if (g !== 1'b0) 
                $fatal(1, "FAIL: [REQ_ALU_BIT_TEST] test_set_bit_absent failed");

            // Reset for next test
            CE = 0;
            #(CLK_PERIOD);
        end
    endtask

    // Task to test clearing a bit that is present
    task test_clear_bit_present();
        begin
            DI = 8'hFF; // All bits set
            ALU_Op = 12'b000000010000; // Clear operation with Tst = 1, Set = 0
            CE = 1;
            #(CLK_PERIOD);
            if (g !== 1'b0) 
                $fatal(1, "FAIL: [REQ_ALU_BIT_TEST] test_clear_bit_present failed");

            // Reset for next test
            CE = 0;
            #(CLK_PERIOD);
        end
    endtask

    // Task to test clearing a bit that is absent
    task test_clear_bit_absent();
        begin
            DI = 8'hFE; // Bit 0 is clear
            ALU_Op = 12'b000000010000; // Clear operation with Tst = 1, Set = 0
            CE = 1;
            #(CLK_PERIOD);
            if (g !== 1'b0) 
                $fatal(1, "FAIL: [REQ_ALU_BIT_TEST] test_clear_bit_absent failed");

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
                $fatal(1, "FAIL: [REQ_ALU_BIT_TEST] test_no_test failed");

            // Reset for next test
            CE = 0;
            #(CLK_PERIOD);
        end
    endtask

endmodule
