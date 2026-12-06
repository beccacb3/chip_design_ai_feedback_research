module tb_REQ_DATA_SHIFT_IN;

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
    reg FWE;
    wire [7:0] RD;
    reg SS;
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
        LSB = 1; // LSB-first
        Mode = 2'b00; // SPI mode 0
        Rate = 3'b000; // Default rate
        DAV = 0;
        TD = 9'b0;
        SS = 1; // Not selecting the slave
        FWE = 0;
        MISO = 0;

        // Reset DUT
        #(CLK_PERIOD) Rst = 0; // Release reset
        #(CLK_PERIOD) Rst = 1; // Assert reset again

        // Test LSB-first capture
        lsb_first_capture();

        // Test MSB-first capture
        msb_first_capture();

        // Test MISO captured high
        miso_captured_high();

        // Test MISO captured low
        miso_captured_low();

        // If all tests pass
        $display("PASS: [REQ_DATA_SHIFT_IN]");
        $finish;
    end

    // Task for LSB-first capture
    task lsb_first_capture;
        begin
            LSB = 1; // Set LSB-first
            TD = 9'b101010101; // Example data to send
            DAV = 1; // Indicate data is available
            SS = 0; // Select slave
            #(CLK_PERIOD); // Wait for one clock cycle
            DAV = 0; // Clear DAV

            // Simulate MISO data
            MISO = 8'b11001100; // Example data received
            #(CLK_PERIOD); // Wait for clock edge

            // Check received data
            if (RD !== 8'b11001100) begin
                $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] LSB-first capture failed");
            end

            SS = 1; // Deselect slave
        end
    endtask

    // Task for MSB-first capture
    task msb_first_capture;
        begin
            LSB = 0; // Set MSB-first
            TD = 9'b101010101; // Example data to send
            DAV = 1; // Indicate data is available
            SS = 0; // Select slave
            #(CLK_PERIOD); // Wait for one clock cycle
            DAV = 0; // Clear DAV

            // Simulate MISO data
            MISO = 8'b11001100; // Example data received
            #(CLK_PERIOD); // Wait for clock edge

            // Check received data
            if (RD !== 8'b00110011) begin // MSB-first should reverse the order
                $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] MSB-first capture failed");
            end

            SS = 1; // Deselect slave
        end
    endtask

    // Task for MISO captured high
    task miso_captured_high;
        begin
            LSB = 1; // Set LSB-first
            TD = 9'b101010101; // Example data to send
            DAV = 1; // Indicate data is available
            SS = 0; // Select slave
            #(CLK_PERIOD); // Wait for one clock cycle
            DAV = 0; // Clear DAV

            // Simulate MISO data
            MISO = 8'b11111111; // All bits high
            #(CLK_PERIOD); // Wait for clock edge

            // Check received data
            if (RD !== 8'b11111111) begin
                $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] MISO captured high failed");
            end

            SS = 1; // Deselect slave
        end
    endtask

    // Task for MISO captured low
    task miso_captured_low;
        begin
            LSB = 1; // Set LSB-first
            TD = 9'b101010101; // Example data to send
            DAV = 1; // Indicate data is available
            SS = 0; // Select slave
            #(CLK_PERIOD); // Wait for one clock cycle
            DAV = 0; // Clear DAV

            // Simulate MISO data
            MISO = 8'b00000000; // All bits low
            #(CLK_PERIOD); // Wait for clock edge

            // Check received data
            if (RD !== 8'b00000000) begin
                $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] MISO captured low failed");
            end

            SS = 1; // Deselect slave
        end
    endtask

endmodule
