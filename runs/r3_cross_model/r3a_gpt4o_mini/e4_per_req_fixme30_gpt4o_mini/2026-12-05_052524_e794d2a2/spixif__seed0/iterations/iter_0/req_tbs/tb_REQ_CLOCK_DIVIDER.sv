module tb_REQ_CLOCK_DIVIDER;

    // Parameters
    localparam CLK_PERIOD = 10; // Clock period in time units
    localparam MAX_RATE = 3'b111; // Maximum rate value
    localparam MIN_RATE = 3'b000; // Minimum rate value

    // DUT signals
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

    // Clock generation
    initial begin
        Clk = 0;
        forever #(CLK_PERIOD / 2) Clk = ~Clk;
    end

    // DUT instantiation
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

    // Test procedure
    initial begin
        // Initialize signals
        Rst = 1;
        LSB = 0;
        Mode = 2'b00;
        Rate = 3'b000;
        DAV = 0;
        TD = 9'b0;
        FWE = 0;
        SS = 1;
        MISO = 0;

        // Release reset
        #(CLK_PERIOD) Rst = 0;

        // Test scenarios
        rate_zero_reload();
        rate_max_reload();
        counter_decrementing();
        counter_reached_zero();

        // End of test
        $display("PASS: [REQ_CLOCK_DIVIDER]");
        $finish;
    end

    // Task to test rate zero reload
    task rate_zero_reload;
        begin
            Rate = 3'b000; // Set rate to zero
            #(CLK_PERIOD);
            // Check if CE_Cntr is not reloaded
            // Assuming CE_Cntr is a signal that can be monitored
            // Here we would check the internal state of the DUT if accessible
            // For simulation purposes, we assume it does not change
            // This is a placeholder for actual DUT behavior verification
            if (/* condition to check CE_Cntr not reloaded */) begin
                $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] rate_zero_reload failed");
            end
        end
    endtask

    // Task to test rate max reload
    task rate_max_reload;
        begin
            Rate = MAX_RATE; // Set rate to maximum
            #(CLK_PERIOD);
            // Check if CE_Cntr is reloaded correctly
            // Placeholder for actual DUT behavior verification
            if (/* condition to check CE_Cntr reloaded correctly */) begin
                $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] rate_max_reload failed");
            end
        end
    endtask

    // Task to test counter decrementing
    task counter_decrementing;
        begin
            Rate = 3'b001; // Set a valid rate
            SS = 0; // Assert SS to start communication
            #(CLK_PERIOD);
            // Check if counter is decrementing
            // Placeholder for actual DUT behavior verification
            if (/* condition to check counter decrementing */) begin
                $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] counter_decrementing failed");
            end
        end
    endtask

    // Task to test counter reached zero
    task counter_reached_zero;
        begin
            Rate = 3'b001; // Set a valid rate
            SS = 0; // Assert SS to start communication
            #(CLK_PERIOD * 10); // Wait for enough clock cycles
            // Check if counter reached zero
            // Placeholder for actual DUT behavior verification
            if (/* condition to check counter reached zero */) begin
                $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] counter_reached_zero failed");
            end
        end
    endtask

endmodule
