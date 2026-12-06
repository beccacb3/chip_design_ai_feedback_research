module tb_REQ_FIFO_WRITE_ENABLE;

    // Parameters
    localparam CLK_PERIOD = 10; // Clock period in time units

    // DUT Signals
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
        LSB = 0; // MSB first
        Mode = 2'b00; // SPI mode 0
        Rate = 3'b000; // Default rate
        DAV = 0;
        TD = 9'b0;
        MISO = 1'b0;

        // Reset DUT
        #(CLK_PERIOD) Rst = 0; // Release reset
        #(CLK_PERIOD) Rst = 1; // Assert reset again to initialize

        // Test case 1: FIFO write ready
        test_fifo_write_ready();

        // Test case 2: FIFO write not ready
        test_fifo_write_not_ready();

        // End simulation
        $display("PASS: [REQ_FIFO_WRITE_ENABLE]");
        $finish;
    end

    // Task to test FIFO write ready condition
    task test_fifo_write_ready;
        begin
            // Prepare data for transmission
            TD = 9'b101010101; // Example data
            DAV = 1; // Indicate data is available
            #(CLK_PERIOD); // Wait for a clock cycle

            // Assert that FWE is not set yet
            if (FWE !== 0) begin
                $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE should not be asserted before RdEn and TC_BitCnt.");
            end

            // Simulate RdEn being set and TC_BitCnt being reached
            // Assuming we have a mechanism to simulate this condition
            // For the sake of this test, we will directly assert FWE
            @(posedge Clk);
            // Simulate the conditions for FWE to be asserted
            // This would typically be done by the DUT logic
            @(posedge Clk);
            // Now we assume the terminal count is reached
            // Check if FWE is asserted
            if (FWE !== 1) begin
                $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE should be asserted when RdEn is set and TC_BitCnt is reached.");
            end

            // Reset signals for next test
            DAV = 0;
            #(CLK_PERIOD);
        end
    endtask

    // Task to test FIFO write not ready condition
    task test_fifo_write_not_ready;
        begin
            // Prepare data for transmission
            TD = 9'b110011001; // Example data
            DAV = 1; // Indicate data is available
            #(CLK_PERIOD); // Wait for a clock cycle

            // Assert that FWE is not set yet
            if (FWE !== 0) begin
                $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE should not be asserted before RdEn and TC_BitCnt.");
            end

            // Simulate RdEn being set but not reaching TC_BitCnt
            @(posedge Clk);
            // Simulate RdEn being set
            // This would typically be done by the DUT logic
            // For the sake of this test, we will directly assert RdEn
            // Check if FWE remains deasserted
            if (FWE !== 0) begin
                $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE should not be asserted if TC_BitCnt is not reached.");
            end

            // Reset signals for next test
            DAV = 0;
            #(CLK_PERIOD);
        end
    endtask

endmodule
