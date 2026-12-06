module tb_REQ_FIFO_WRITE_ENABLE;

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
        LSB = 0; // MSB first
        Mode = 2'b00; // SPI mode 0
        Rate = 3'b000; // Default rate
        DAV = 0;
        TD = 9'b0;
        MISO = 8'b0;

        // Release reset
        #(CLK_PERIOD) Rst = 0;
        #(CLK_PERIOD) Rst = 1;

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
            @(posedge Clk);
            // Simulate RdEn being set
            // Assuming RdEn is a condition that is internally managed by the DUT
            // Wait for the next clock cycle to allow DUT to process
            @(posedge Clk);
            // Check if FWE is asserted
            if (FWE !== 1) begin
                $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE should be asserted when RdEn is set and TC_BitCnt is reached.");
            end

            // Reset conditions
            DAV = 0; // Clear data available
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

            // Simulate RdEn not being set
            @(posedge Clk);
            // Ensure FWE is not asserted
            if (FWE !== 0) begin
                $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE should not be asserted when RdEn is not set.");
            end

            // Reset conditions
            DAV = 0; // Clear data available
            #(CLK_PERIOD);
        end
    endtask

endmodule
