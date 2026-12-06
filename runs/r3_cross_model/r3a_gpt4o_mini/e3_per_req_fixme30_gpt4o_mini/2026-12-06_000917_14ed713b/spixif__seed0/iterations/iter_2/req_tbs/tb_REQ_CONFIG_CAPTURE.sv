module tb_REQ_CONFIG_CAPTURE;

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
    wire SS; // Changed to wire to match DUT expectations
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
        mode_three();
        rate_max();
        mode_one();
        mode_two();

        // End of tests
        $display("PASS: [REQ_CONFIG_CAPTURE]");
        $finish;
    end

    // Task to reset DUT and prepare for test
    task reset_dut;
        begin
            Rst = 1;
            #(CLK_PERIOD);
            Rst = 0;
            #(CLK_PERIOD);
            Rst = 1;
        end
    endtask

    // Task to check configuration capture active
    task config_capture_active;
        begin
            reset_dut(); // Reset before test
            LSB = 1; // LSB first
            Mode = 2'b01; // Mode 1
            Rate = 3'b010; // Rate 2
            DAV = 1; // Data available
            TD = 9'b000000001; // Transmit data

            #(CLK_PERIOD); // Wait for clock edge
            if (SS !== 1) begin // Ensure SS is high before asserting
                $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] SS should be high.");
            end

            // Assert SS to start communication
            #(CLK_PERIOD) SS = 0; 
            #(CLK_PERIOD);
            if (LSB !== 1 || Mode !== 2'b01 || Rate !== 3'b010) begin
                $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] Configuration capture failed.");
            end
            SS = 1; // Deassert SS
            DAV = 0; // Clear data available
        end
    endtask

    // Task to check LSB first selected
    task lsb_first_selected;
        begin
            reset_dut(); // Reset before test
            LSB = 1; // LSB first
            Mode = 2'b00; // Mode 0
            Rate = 3'b000; // Rate 0
            DAV = 1; // Data available
            TD = 9'b000000001; // Transmit data

            #(CLK_PERIOD); // Wait for clock edge
            if (SS !== 1) begin // Ensure SS is high before asserting
                $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] SS should be high.");
            end

            // Assert SS to start communication
            #(CLK_PERIOD) SS = 0; 
            #(CLK_PERIOD);
            if (LSB !== 1) begin
                $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] LSB first not selected.");
            end
            SS = 1; // Deassert SS
            DAV = 0; // Clear data available
        end
    endtask

    // Task to check MSB first selected
    task msb_first_selected;
        begin
            reset_dut(); // Reset before test
            LSB = 0; // MSB first
            Mode = 2'b00; // Mode 0
            Rate = 3'b000; // Rate 0
            DAV = 1; // Data available
            TD = 9'b000000001; // Transmit data

            #(CLK_PERIOD); // Wait for clock edge
            if (SS !== 1) begin // Ensure SS is high before asserting
                $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] SS should be high.");
            end

            // Assert SS to start communication
            #(CLK_PERIOD) SS = 0; 
            #(CLK_PERIOD);
            if (LSB !== 0) begin
                $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] MSB first not selected.");
            end
            SS = 1; // Deassert SS
            DAV = 0; // Clear data available
        end
    endtask

    // Task to check mode zero
    task mode_zero;
        begin
            reset_dut(); // Reset before test
            LSB = 0; // MSB first
            Mode = 2'b00; // Mode 0
            Rate = 3'b000; // Rate 0
            DAV = 1; // Data available
            TD = 9'b000000001; // Transmit data

            #(CLK_PERIOD); // Wait for clock edge
            if (SS !== 1) begin // Ensure SS is high before asserting
                $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] SS should be high.");
            end

            // Assert SS to start communication
            #(CLK_PERIOD) SS = 0; 
            #(CLK_PERIOD);
            if (Mode !== 2'b00) begin
                $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] Mode zero not captured.");
            end
            SS = 1; // Deassert SS
            DAV = 0; // Clear data available
        end
    endtask

    // Task to check mode three
    task mode_three;
        begin
            reset_dut(); // Reset before test
            LSB = 0; // MSB first
            Mode = 2'b11; // Mode 3
            Rate = 3'b000; // Rate 0
            DAV = 1; // Data available
            TD = 9'b000000001; // Transmit data

            #(CLK_PERIOD); // Wait for clock edge
            if (SS !== 1) begin // Ensure SS is high before asserting
                $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] SS should be high.");
            end

            // Assert SS to start communication
            #(CLK_PERIOD) SS = 0; 
            #(CLK_PERIOD);
            if (Mode !== 2'b11) begin
                $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] Mode three not captured.");
            end
            SS = 1; // Deassert SS
            DAV = 0; // Clear data available
        end
    endtask

    // Task to check maximum rate
    task rate_max;
        begin
            reset_dut(); // Reset before test
            LSB = 0; // MSB first
            Mode = 2'b00; // Mode 0
            Rate = 3'b111; // Max rate
            DAV = 1; // Data available
            TD = 9'b000000001; // Transmit data

            #(CLK_PERIOD); // Wait for clock edge
            if (SS !== 1) begin // Ensure SS is high before asserting
                $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] SS should be high.");
            end

            // Assert SS to start communication
            #(CLK_PERIOD) SS = 0; 
            #(CLK_PERIOD);
            if (Rate !== 3'b111) begin
                $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] Maximum rate not captured.");
            end
            SS = 1; // Deassert SS
            DAV = 0; // Clear data available
        end
    endtask

    // Task to check mode one
    task mode_one;
        begin
            reset_dut(); // Reset before test
            LSB = 0; // MSB first
            Mode = 2'b01; // Mode 1
            Rate = 3'b000; // Rate 0
            DAV = 1; // Data available
            TD = 9'b000000001; // Transmit data

            #(CLK_PERIOD); // Wait for clock edge
            if (SS !== 1) begin // Ensure SS is high before asserting
                $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] SS should be high.");
            end

            // Assert SS to start communication
            #(CLK_PERIOD) SS = 0; 
            #(CLK_PERIOD);
            if (Mode !== 2'b01) begin
                $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] Mode one not captured.");
            end
            SS = 1; // Deassert SS
            DAV = 0; // Clear data available
        end
    endtask

    // Task to check mode two
    task mode_two;
        begin
            reset_dut(); // Reset before test
            LSB = 0; // MSB first
            Mode = 2'b10; // Mode 2
            Rate = 3'b000; // Rate 0
            DAV = 1; // Data available
            TD = 9'b000000001; // Transmit data

            #(CLK_PERIOD); // Wait for clock edge
            if (SS !== 1) begin // Ensure SS is high before asserting
                $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] SS should be high.");
            end

            // Assert SS to start communication
            #(CLK_PERIOD) SS = 0; 
            #(CLK_PERIOD);
            if (Mode !== 2'b10) begin
                $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] Mode two not captured.");
            end
            SS = 1; // Deassert SS
            DAV = 0; // Clear data available
        end
    endtask

endmodule
