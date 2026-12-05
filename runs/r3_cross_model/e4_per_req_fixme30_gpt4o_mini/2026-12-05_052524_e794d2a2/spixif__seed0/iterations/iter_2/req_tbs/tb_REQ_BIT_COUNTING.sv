module tb_REQ_BIT_COUNTING;

    // Parameters
    localparam CLK_PERIOD = 10; // Clock period in time units

    // DUT signals
    reg Rst;
    reg Clk;
    reg LSB;
    reg [1:0] Mode;
    reg [2:0] Rate;
    reg DAV;
    reg [8:0] TD;
    wire FRE;
    wire FWE;
    wire [7:0] RD;
    wire SS;
    wire SCK;
    wire MOSI;
    reg MISO;

    // Instantiate the DUT
    SPIxIF dut (
        .Rst(Rst),
        .Clk(Clk),
        .LSB(LSB),
        .Mode(Mode),
        .Rate(Rate),
        .DAV(DAV),
        .TD(TD),
        .FRE(FRE),
        .FWE(FWE),
        .RD(RD),
        .SS(SS),
        .SCK(SCK),
        .MOSI(MOSI),
        .MISO(MISO)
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
        LSB = 0;
        Mode = 2'b00;
        Rate = 3'b000;
        DAV = 0;
        TD = 9'b0;
        MISO = 1'b0;

        // Apply reset
        #(CLK_PERIOD);
        Rst = 0;
        #(CLK_PERIOD);

        // Test bit counter reset
        test_bit_counter_reset();

        // Test bit counter decrement
        test_bit_counter_decrement();

        // Test terminal count reached
        test_terminal_count_reached();

        // If all tests pass
        $display("PASS: [REQ_BIT_COUNTING]");
        $finish;
    end

    // Task to test bit counter reset
    task test_bit_counter_reset();
        // Start a new transfer
        DAV = 1;
        TD = 9'b101010101; // Example data
        #(CLK_PERIOD);
        DAV = 0;

        // Wait for the DUT to process
        #(CLK_PERIOD * 10); // Wait enough time for the transfer to complete

        // Check if the bit counter is reset to 7
        if (dut.BitCnt !== 7) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] Bit counter not reset to 7 after new transfer.");
        end
    endtask

    // Task to test bit counter decrement
    task test_bit_counter_decrement();
        // Start a new transfer
        DAV = 1;
        TD = 9'b101010101; // Example data
        #(CLK_PERIOD);
        DAV = 0;

        // Wait for the DUT to process
        #(CLK_PERIOD * 10); // Wait enough time for the transfer to complete

        // Simulate CE_BitCnt events
        for (int i = 6; i >= 0; i--) begin
            // Generate CE_BitCnt event
            #(CLK_PERIOD); // Wait for a clock cycle
            // Check if the bit counter decrements correctly
            if (dut.BitCnt !== i) begin
                $fatal(1, "FAIL: [REQ_BIT_COUNTING] Bit counter did not decrement correctly.");
            end
        end
    endtask

    // Task to test terminal count reached
    task test_terminal_count_reached();
        // Start a new transfer
        DAV = 1;
        TD = 9'b101010101; // Example data
        #(CLK_PERIOD);
        DAV = 0;

        // Wait for the DUT to process
        #(CLK_PERIOD * 10); // Wait enough time for the transfer to complete

        // Check if terminal count is reached
        if (dut.TC_BitCnt !== 1) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] Terminal count not reached after transfer.");
        end
    endtask

endmodule
