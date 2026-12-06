module tb_REQ_BIT_COUNTING;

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

    // DUT Instance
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

    // Clock Generation
    initial begin
        Clk = 0;
        forever #(CLK_PERIOD / 2) Clk = ~Clk;
    end

    // Test Procedure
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

        // Test Case 1: Bit Counter Reset
        Ld_and_check(1);
        #(CLK_PERIOD); // Allow time for loading
        if (dut.BitCnt !== 7) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] bit_counter_reset failed");
        end

        // Test Case 2: Bit Counter Decrement
        Ld_and_check(1);
        #(CLK_PERIOD); // Allow time for loading
        for (int i = 0; i < 7; i++) begin
            #(CLK_PERIOD); // Wait for clock edge
            if (dut.BitCnt !== 6 - i) begin
                $fatal(1, "FAIL: [REQ_BIT_COUNTING] bit_counter_decrement failed at count %0d", 6 - i);
            end
        end

        // Test Case 3: Terminal Count Reached
        Ld_and_check(1);
        #(CLK_PERIOD); // Allow time for loading
        for (int i = 0; i < 7; i++) begin
            #(CLK_PERIOD); // Wait for clock edge
        end
        if (dut.TC_BitCnt !== 1) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] terminal_count_reached failed");
        end

        // End of tests
        $display("PASS: [REQ_BIT_COUNTING]");
        $finish;
    end

    // Task to load data and check the bit counter
    task Ld_and_check(input bit load);
        begin
            if (load) begin
                DAV = 1;
                TD = 9'b101010101; // Example data
                #(CLK_PERIOD); // Allow time for DUT to process DAV
                DAV = 0;
            end
        end
    endtask

endmodule
