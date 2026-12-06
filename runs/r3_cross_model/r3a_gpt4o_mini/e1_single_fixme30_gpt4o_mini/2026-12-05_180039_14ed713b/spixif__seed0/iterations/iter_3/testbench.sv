module tb_SPIxIF;

    // Parameters
    localparam CLK_PERIOD = 10; // Clock period in time units
    localparam TIMEOUT = 100; // Timeout for wait conditions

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
        Rate = 3'b000; // Minimum rate
        DAV = 0;
        TD = 9'b0;
        MISO = 8'b0;

        // Reset DUT
        #(CLK_PERIOD) Rst = 0; // Release reset
        #(CLK_PERIOD) Rst = 1; // Assert reset again

        // Test cases
        test_basic_transmission();
        test_lsb_first_transmission();
        test_spi_modes();
        test_data_rates();
        test_fifo_signals();

        // All tests passed
        $display("ALL TESTS PASSED");
        $finish;
    end

    // Task for basic transmission and reception
    task test_basic_transmission();
        TD = 9'b101010101; // Example data
        DAV = 1; // Indicate data is available
        #(CLK_PERIOD); // Wait for one clock cycle
        DAV = 0; // Clear DAV

        if (!wait_for_signals(FRE, FWE)) return;

        // Check received data
        if (RD !== 8'b01010101) begin // Expected received data
            $fatal(1, "FAIL: Basic transmission failed. Expected RD = 01010101, got RD = %b", RD);
        end
    endtask

    // Task for LSB first transmission
    task test_lsb_first_transmission();
        LSB = 1; // Set LSB first
        TD = 9'b110011001; // Example data
        DAV = 1; // Indicate data is available
        #(CLK_PERIOD);
        DAV = 0;

        if (!wait_for_signals(FRE, FWE)) return;

        // Check received data
        if (RD !== 8'b10011001) begin // Expected received data
            $fatal(1, "FAIL: LSB first transmission failed. Expected RD = 10011001, got RD = %b", RD);
        end
    endtask

    // Task for testing different SPI modes
    task test_spi_modes();
        for (int i = 0; i < 4; i++) begin
            Mode = i[1:0]; // Set SPI mode
            TD = 9'b11110000; // Example data
            DAV = 1; // Indicate data is available
            #(CLK_PERIOD);
            DAV = 0;

            if (!wait_for_signals(FRE, FWE)) return;

            // Check received data based on mode
            if (RD !== 8'b00001111) begin // Expected received data
                $fatal(1, "FAIL: SPI mode %0d failed. Expected RD = 00001111, got RD = %b", i, RD);
            end
        end
    endtask

    // Task for testing data rates
    task test_data_rates();
        for (int i = 0; i < 8; i++) begin
            Rate = i[2:0]; // Set data rate
            TD = 9'b10101010; // Example data
            DAV = 1; // Indicate data is available
            #(CLK_PERIOD);
            DAV = 0;

            if (!wait_for_signals(FRE, FWE)) return;

            // Check received data
            if (RD !== 8'b01010101) begin // Expected received data
                $fatal(1, "FAIL: Data rate %0d failed. Expected RD = 01010101, got RD = %b", i, RD);
            end
        end
    endtask

    // Task for checking FRE and FWE signals
    task test_fifo_signals();
        TD = 9'b111111111; // Example data
        DAV = 1; // Indicate data is available
        #(CLK_PERIOD);
        DAV = 0;

        if (!wait_for_signals(FRE, 1)) return; // Wait for FRE

        if (!FWE) begin
            $fatal(1, "FAIL: FWE should be asserted when FRE is high.");
        end

        // Check FRE state after clearing FWE
        #(CLK_PERIOD);
        if (FRE) begin
            $fatal(1, "FAIL: FRE should not be high when FWE is cleared.");
        end
    endtask

    // Helper task to wait for signals with timeout
    task wait_for_signals(input bit signal1, input bit signal2);
        int timeout_counter = 0;
        while (!(signal1 && signal2) && (timeout_counter < TIMEOUT)) begin
            #(CLK_PERIOD);
            timeout_counter++;
        end
        if (timeout_counter >= TIMEOUT) begin
            $fatal(1, "FAIL: Timeout waiting for signals.");
        end
    endtask

endmodule
