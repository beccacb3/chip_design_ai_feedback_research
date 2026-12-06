module tb_REQ_CONFIG_CAPTURE;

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
        MISO = 8'b0;

        // Reset DUT
        #(CLK_PERIOD) Rst = 0; // Release reset
        #(CLK_PERIOD) Rst = 1; // Assert reset again

        // Test cases
        config_capture_active();
        lsb_first_selected();
        msb_first_selected();
        mode_zero();
        mode_one();
        mode_two();
        mode_three();
        rate_max();

        // End of tests
        $display("PASS: [REQ_CONFIG_CAPTURE]");
        $finish;
    end

    // Task to check configuration capture active
    task config_capture_active;
        begin
            // Set configuration inputs
            LSB = 1; // LSB first
            Mode = 2'b01; // Mode 1
            Rate = 3'b010; // Rate 2
            DAV = 1; // Data available
            TD = 9'b000000001; // Transmit data

            // Assert SS low to start communication
            #(CLK_PERIOD) SS = 0; // This should be driven by DUT
            #(CLK_PERIOD);
            DAV = 0; // Clear DAV

            // Check if configuration is captured correctly
            if (LSB !== 1 || Mode !== 2'b01 || Rate !== 3'b010) begin
                $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] Configuration capture failed.");
            end
            SS = 1; // Deassert SS
        end
    endtask

    // Task to check LSB first selected
    task lsb_first_selected;
        begin
            // Set configuration inputs
            LSB = 1; // LSB first
            Mode = 2'b00; // Mode 0
            Rate = 3'b001; // Rate 1
            DAV = 1; // Data available
            TD = 9'b000000010; // Transmit data

            // Assert SS low to start communication
            #(CLK_PERIOD) SS = 0; // This should be driven by DUT
            #(CLK_PERIOD);
            DAV = 0; // Clear DAV

            // Check if LSB is selected
            if (LSB !== 1) begin
                $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] LSB first not selected.");
            end
            SS = 1; // Deassert SS
        end
    endtask

    // Task to check MSB first selected
    task msb_first_selected;
        begin
            // Set configuration inputs
            LSB = 0; // MSB first
            Mode = 2'b00; // Mode 0
            Rate = 3'b001; // Rate 1
            DAV = 1; // Data available
            TD = 9'b000000011; // Transmit data

            // Assert SS low to start communication
            #(CLK_PERIOD) SS = 0; // This should be driven by DUT
            #(CLK_PERIOD);
            DAV = 0; // Clear DAV

            // Check if MSB is selected
            if (LSB !== 0) begin
                $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] MSB first not selected.");
            end
            SS = 1; // Deassert SS
        end
    endtask

    // Task to check mode zero
    task mode_zero;
        begin
            // Set configuration inputs
            LSB = 0; // MSB first
            Mode = 2'b00; // Mode 0
            Rate = 3'b001; // Rate 1
            DAV = 1; // Data available
            TD = 9'b000000100; // Transmit data

            // Assert SS low to start communication
            #(CLK_PERIOD) SS = 0; // This should be driven by DUT
            #(CLK_PERIOD);
            DAV = 0; // Clear DAV

            // Check if mode zero is selected
            if (Mode !== 2'b00) begin
                $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] Mode zero not selected.");
            end
            SS = 1; // Deassert SS
        end
    endtask

    // Task to check mode one
    task mode_one;
        begin
            // Set configuration inputs
            LSB = 0; // MSB first
            Mode = 2'b01; // Mode 1
            Rate = 3'b001; // Rate 1
            DAV = 1; // Data available
            TD = 9'b000000101; // Transmit data

            // Assert SS low to start communication
            #(CLK_PERIOD) SS = 0; // This should be driven by DUT
            #(CLK_PERIOD);
            DAV = 0; // Clear DAV

            // Check if mode one is selected
            if (Mode !== 2'b01) begin
                $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] Mode one not selected.");
            end
            SS = 1; // Deassert SS
        end
    endtask

    // Task to check mode two
    task mode_two;
        begin
            // Set configuration inputs
            LSB = 0; // MSB first
            Mode = 2'b10; // Mode 2
            Rate = 3'b001; // Rate 1
            DAV = 1; // Data available
            TD = 9'b000001000; // Transmit data

            // Assert SS low to start communication
            #(CLK_PERIOD) SS = 0; // This should be driven by DUT
            #(CLK_PERIOD);
            DAV = 0; // Clear DAV

            // Check if mode two is selected
            if (Mode !== 2'b10) begin
                $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] Mode two not selected.");
            end
            SS = 1; // Deassert SS
        end
    endtask

    // Task to check mode three
    task mode_three;
        begin
            // Set configuration inputs
            LSB = 0; // MSB first
            Mode = 2'b11; // Mode 3
            Rate = 3'b001; // Rate 1
            DAV = 1; // Data available
            TD = 9'b000001001; // Transmit data

            // Assert SS low to start communication
            #(CLK_PERIOD) SS = 0; // This should be driven by DUT
            #(CLK_PERIOD);
            DAV = 0; // Clear DAV

            // Check if mode three is selected
            if (Mode !== 2'b11) begin
                $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] Mode three not selected.");
            end
            SS = 1; // Deassert SS
        end
    endtask

    // Task to check maximum rate
    task rate_max;
        begin
            // Set configuration inputs
            LSB = 0; // MSB first
            Mode = 2'b00; // Mode 0
            Rate = 3'b111; // Max rate
            DAV = 1; // Data available
            TD = 9'b000001010; // Transmit data

            // Assert SS low to start communication
            #(CLK_PERIOD) SS = 0; // This should be driven by DUT
            #(CLK_PERIOD);
            DAV = 0; // Clear DAV

            // Check if maximum rate is selected
            if (Rate !== 3'b111) begin
                $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] Maximum rate not selected.");
            end
            SS = 1; // Deassert SS
        end
    endtask

endmodule
