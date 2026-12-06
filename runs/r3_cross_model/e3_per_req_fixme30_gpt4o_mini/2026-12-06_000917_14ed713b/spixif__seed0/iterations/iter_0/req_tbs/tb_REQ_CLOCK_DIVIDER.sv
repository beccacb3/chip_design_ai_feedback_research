module tb_REQ_CLOCK_DIVIDER;

    // Parameters
    localparam CLK_PERIOD = 10; // Clock period in ns
    localparam RATE_WIDTH = 3;   // Rate input width
    localparam TD_WIDTH = 9;      // Transmit Data width
    localparam RD_WIDTH = 8;      // Received Data width

    // DUT signals
    reg Rst;
    reg Clk;
    reg LSB;
    reg [1:0] Mode;
    reg [RATE_WIDTH-1:0] Rate;
    reg DAV;
    reg [TD_WIDTH-1:0] TD;
    reg MISO;
    wire FRE;
    wire FWE;
    wire [RD_WIDTH-1:0] RD;
    wire SS;
    wire SCK;
    wire MOSI;

    // Instantiate the DUT
    SPIxIF dut (
        .Rst(Rst),
        .Clk(Clk),
        .LSB(LSB),
        .Mode(Mode),
        .Rate(Rate),
        .DAV(DAV),
        .TD(TD),
        .MISO(MISO),
        .FRE(FRE),
        .FWE(FWE),
        .RD(RD),
        .SS(SS),
        .SCK(SCK),
        .MOSI(MOSI)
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
        Mode = 2'b00; // Default mode
        Rate = 3'b000; // Default rate
        DAV = 0;
        TD = 9'b0;
        MISO = 0;

        // Release reset
        #(CLK_PERIOD) Rst = 0;

        // Test scenarios
        test_rate_zero_reload();
        test_rate_max_reload();
        test_counter_decrementing();
        test_counter_reached_zero();

        // End simulation
        $display("PASS: [REQ_CLOCK_DIVIDER]");
        $finish;
    end

    // Test rate zero reload
    task test_rate_zero_reload();
        Rate = 3'b000; // Set rate to zero
        #(CLK_PERIOD);
        // Check if CE_Cntr is reloaded correctly
        // Assuming CE_Cntr should not decrement when rate is zero
        // Check FRE and FWE are not asserted
        if (FRE !== 0 || FWE !== 0) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] rate_zero_reload failed");
        end
    endtask

    // Test rate max reload
    task test_rate_max_reload();
        Rate = 3'b111; // Set rate to maximum
        #(CLK_PERIOD);
        // Check if CE_Cntr is reloaded correctly
        // Assuming CE_Cntr should be set to a specific value based on Rate
        // Check FRE and FWE are not asserted
        if (FRE !== 0 || FWE !== 0) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] rate_max_reload failed");
        end
    endtask

    // Test counter decrementing
    task test_counter_decrementing();
        Rate = 3'b001; // Set a valid rate
        DAV = 1; // Indicate data is available
        TD = 9'b101010101; // Sample data
        #(CLK_PERIOD);
        // Assert SS low to start communication
        SS = 0;
        #(CLK_PERIOD);
        // Check if counter is decrementing
        // Assuming we have a way to check the counter value
        // This is a placeholder for actual counter checking logic
        // Check FRE and FWE are asserted after transmission
        if (FRE !== 1 || FWE !== 1) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] counter_decrementing failed");
        end
        SS = 1; // End communication
    endtask

    // Test counter reached zero
    task test_counter_reached_zero();
        Rate = 3'b010; // Set a valid rate
        DAV = 1; // Indicate data is available
        TD = 9'b110110110; // Sample data
        #(CLK_PERIOD);
        // Assert SS low to start communication
        SS = 0;
        #(CLK_PERIOD);
        // Check if counter reaches zero
        // Assuming we have a way to check the counter value
        // This is a placeholder for actual counter checking logic
        // Check FRE and FWE are asserted after transmission
        if (FRE !== 1 || FWE !== 1) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] counter_reached_zero failed");
        end
        SS = 1; // End communication
    endtask

endmodule
