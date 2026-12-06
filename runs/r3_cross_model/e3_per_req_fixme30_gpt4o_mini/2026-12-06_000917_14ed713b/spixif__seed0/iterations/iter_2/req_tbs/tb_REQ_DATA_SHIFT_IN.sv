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
        LSB = 1; // LSB-first
        Mode = 2'b00; // SPI mode 0
        Rate = 3'b000; // Default rate
        DAV = 0;
        TD = 9'b0;
        MISO = 0;

        // Reset DUT
        #(CLK_PERIOD) Rst = 0; // Release reset
        #(CLK_PERIOD) Rst = 1; // Assert reset again
        #(CLK_PERIOD); // Allow time for DUT to stabilize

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
            // Prepare data to send
            TD = 9'b000000001; // Sending 1
            DAV = 1; // Data available
            #(CLK_PERIOD); // Wait for one clock cycle
            DAV = 0; // Clear DAV

            // Simulate clock cycles for data capture
            repeat (9) begin
                #(CLK_PERIOD);
                MISO = TD[0]; // Capture LSB
                TD = TD >> 1; // Shift right for next bit
            end

            // Allow time for DUT to process
            #(CLK_PERIOD);
            // Check received data
            if (RD !== 8'b00000001) begin
                $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] LSB-first capture failed");
            end
        end
    endtask

    // Task for MSB-first capture
    task msb_first_capture;
        begin
            // Prepare data to send
            TD = 9'b100000000; // Sending 128
            LSB = 0; // MSB-first
            DAV = 1; // Data available
            #(CLK_PERIOD); // Wait for one clock cycle
            DAV = 0; // Clear DAV

            // Simulate clock cycles for data capture
            repeat (9) begin
                #(CLK_PERIOD);
                MISO = TD[8]; // Capture MSB
                TD = TD << 1; // Shift left for next bit
            end

            // Allow time for DUT to process
            #(CLK_PERIOD);
            // Check received data
            if (RD !== 8'b10000000) begin
                $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] MSB-first capture failed");
            end
        end
    endtask

    // Task for MISO captured high
    task miso_captured_high;
        begin
            // Prepare data to send
            TD = 9'b000000001; // Sending 1
            DAV = 1; // Data available
            #(CLK_PERIOD); // Wait for one clock cycle
            DAV = 0; // Clear DAV

            // Simulate clock cycles for data capture
            repeat (9) begin
                #(CLK_PERIOD);
                MISO = 1; // Simulate MISO high
            end

            // Allow time for DUT to process
            #(CLK_PERIOD);
            // Check received data
            if (RD !== 8'b11111111) begin
                $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] MISO captured high failed");
            end
        end
    endtask

    // Task for MISO captured low
    task miso_captured_low;
        begin
            // Prepare data to send
            TD = 9'b000000001; // Sending 1
            DAV = 1; // Data available
            #(CLK_PERIOD); // Wait for one clock cycle
            DAV = 0; // Clear DAV

            // Simulate clock cycles for data capture
            repeat (9) begin
                #(CLK_PERIOD);
                MISO = 0; // Simulate MISO low
            end

            // Allow time for DUT to process
            #(CLK_PERIOD);
            // Check received data
            if (RD !== 8'b00000000) begin
                $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] MISO captured low failed");
            end
        end
    endtask

endmodule
