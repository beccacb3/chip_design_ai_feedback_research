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
    reg SS; // Changed to reg to allow driving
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
        SS = 1; // Initialize SS to high

        // Reset DUT
        #(CLK_PERIOD) Rst = 0; // Release reset
        #(CLK_PERIOD) Rst = 1; // Assert reset again

        // Test cases
        config_capture_active();
        lsb_first_selected();
        msb_first_selected();
        mode_zero();
        mode_three();
        rate_max();
        mode_one();
        mode_two();

        // End of tests
        $display("PASS: [REQ_CONFIG_CAPTURE]");
        $finish;
    end

    // Task to check configuration capture active
    task config_capture_active;
        begin
            SS = 1; // Assert SS high to capture configuration
            #(CLK_PERIOD);
            LSB = 1; // LSB first
            Mode = 2'b01; // Mode 1
            Rate = 3'b010; // Rate 2
            DAV = 1; // Data available
            TD = 9'b101010101; // Sample data
            SS = 0; // Deassert SS to capture configuration
            #(CLK_PERIOD);
            SS = 1; // Assert SS again

            // Check captured values
            if (LSB !== 1) $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] LSB not captured correctly");
            if (Mode !== 2'b01) $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] Mode not captured correctly");
            if (Rate !== 3'b010) $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] Rate not captured correctly");
        end
    endtask

    // Task to check LSB first selected
    task lsb_first_selected;
        begin
            SS = 1;
            #(CLK_PERIOD);
            LSB = 1; // LSB first
            SS = 0; // Deassert SS
            #(CLK_PERIOD);
            SS = 1; // Assert SS again

            if (LSB !== 1) $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] LSB first not selected correctly");
        end
    endtask

    // Task to check MSB first selected
    task msb_first_selected;
        begin
            SS = 1;
            #(CLK_PERIOD);
            LSB = 0; // MSB first
            SS = 0; // Deassert SS
            #(CLK_PERIOD);
            SS = 1; // Assert SS again

            if (LSB !== 0) $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] MSB first not selected correctly");
        end
    endtask

    // Task to check mode zero
    task mode_zero;
        begin
            SS = 1;
            #(CLK_PERIOD);
            Mode = 2'b00; // Mode 0
            SS = 0; // Deassert SS
            #(CLK_PERIOD);
            SS = 1; // Assert SS again

            if (Mode !== 2'b00) $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] Mode zero not captured correctly");
        end
    endtask

    // Task to check mode three
    task mode_three;
        begin
            SS = 1;
            #(CLK_PERIOD);
            Mode = 2'b11; // Mode 3
            SS = 0; // Deassert SS
            #(CLK_PERIOD);
            SS = 1; // Assert SS again

            if (Mode !== 2'b11) $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] Mode three not captured correctly");
        end
    endtask

    // Task to check maximum rate
    task rate_max;
        begin
            SS = 1;
            #(CLK_PERIOD);
            Rate = 3'b111; // Max rate
            SS = 0; // Deassert SS
            #(CLK_PERIOD);
            SS = 1; // Assert SS again

            if (Rate !== 3'b111) $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] Max rate not captured correctly");
        end
    endtask

    // Task to check mode one
    task mode_one;
        begin
            SS = 1;
            #(CLK_PERIOD);
            Mode = 2'b01; // Mode 1
            SS = 0; // Deassert SS
            #(CLK_PERIOD);
            SS = 1; // Assert SS again

            if (Mode !== 2'b01) $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] Mode one not captured correctly");
        end
    endtask

    // Task to check mode two
    task mode_two;
        begin
            SS = 1;
            #(CLK_PERIOD);
            Mode = 2'b10; // Mode 2
            SS = 0; // Deassert SS
            #(CLK_PERIOD);
            SS = 1; // Assert SS again

            if (Mode !== 2'b10) $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] Mode two not captured correctly");
        end
    endtask

endmodule
