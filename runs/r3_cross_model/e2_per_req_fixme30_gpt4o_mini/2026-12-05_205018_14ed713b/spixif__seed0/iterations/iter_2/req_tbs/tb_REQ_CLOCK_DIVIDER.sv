module tb_REQ_CLOCK_DIVIDER;

    // Parameters
    localparam CLK_PERIOD = 10; // Clock period in time units
    localparam MAX_RATE = 3'b111; // Maximum rate value (3 bits)
    localparam MIN_RATE = 3'b000; // Minimum rate value (0)

    // DUT signals
    reg Rst;
    reg Clk;
    reg LSB;
    reg [1:0] Mode;
    reg [2:0] Rate;
    reg DAV;
    reg [8:0] TD;
    reg MISO;
    wire FRE;
    wire FWE;
    wire [7:0] RD;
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
        Mode = 2'b00;
        Rate = MIN_RATE;
        DAV = 0;
        TD = 9'b0;
        MISO = 0;

        // Apply reset
        #(CLK_PERIOD);
        Rst = 0;
        #(CLK_PERIOD);

        // Test scenarios
        rate_zero_reload();
        rate_max_reload();
        counter_decrementing();
        counter_reached_zero();

        // End of test
        $display("PASS: [REQ_CLOCK_DIVIDER]");
        $finish;
    end

    // Task for testing rate zero reload
    task rate_zero_reload;
        begin
            Rate = MIN_RATE; // Set rate to zero
            #(CLK_PERIOD);
            // Ensure Ld is not asserted
            dut.Ld = 0; 
            #(CLK_PERIOD);
            // Check if CE_Cntr is not loaded
            if (dut.CE_Cntr != 0) begin
                $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] rate_zero_reload: CE_Cntr should not be loaded.");
            end
        end
    endtask

    // Task for testing rate max reload
    task rate_max_reload;
        begin
            Rate = MAX_RATE; // Set rate to maximum
            #(CLK_PERIOD);
            dut.Ld = 1; // Load the counter
            #(CLK_PERIOD);
            dut.Ld = 0; // Release load
            // Check if CE_Cntr is loaded correctly
            if (dut.CE_Cntr != 7) begin
                $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] rate_max_reload: CE_Cntr should be loaded with 7.");
            end
        end
    endtask

    // Task for testing counter decrementing
    task counter_decrementing;
        begin
            Rate = 3'b001; // Set rate to 1
            #(CLK_PERIOD);
            dut.Ld = 1; // Load the counter
            #(CLK_PERIOD);
            dut.Ld = 0; // Release load
            // Wait for a few clock cycles to allow decrementing
            repeat (5) @(posedge Clk);
            // Check if CE_Cntr is decremented
            if (dut.CE_Cntr != 0) begin
                $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] counter_decrementing: CE_Cntr should have decremented.");
            end
        end
    endtask

    // Task for testing counter reached zero
    task counter_reached_zero;
        begin
            Rate = 3'b001; // Set rate to 1
            #(CLK_PERIOD);
            dut.Ld = 1; // Load the counter
            #(CLK_PERIOD);
            dut.Ld = 0; // Release load
            // Wait for the counter to reach zero
            repeat (3) @(posedge Clk); // Increased wait time
            // Check if FRE is asserted
            if (!dut.FRE) begin
                $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] counter_reached_zero: FRE should be asserted when counter reaches zero.");
            end
        end
    endtask

endmodule
