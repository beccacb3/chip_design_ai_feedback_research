module tb_REQ_11;

    // Parameters
    localparam WORD_LEN = 8;
    localparam PRESCALLER_SIZE = 3; // 3 bits for prescaler

    // DUT signals
    reg clk;
    reg rst;
    reg [WORD_LEN-1:0] data;
    reg wr;
    reg rd;
    reg [PRESCALLER_SIZE-1:0] prescaller;
    reg lsbfirst;
    reg [1:0] mode;
    reg res_senderr;
    reg miso;
    wire buffempty;
    wire sck;
    wire mosi;
    wire ss;
    wire senderr;
    wire charreceived;

    // Instantiate the DUT
    spi_master dut (
        .clk(clk),
        .rst(rst),
        .data(data),
        .wr(wr),
        .rd(rd),
        .buffempty(buffempty),
        .prescaller(prescaller),
        .sck(sck),
        .mosi(mosi),
        .miso(miso),
        .ss(ss),
        .lsbfirst(lsbfirst),
        .mode(mode),
        .senderr(senderr),
        .res_senderr(res_senderr),
        .charreceived(charreceived)
    );

    // Clock generation
    initial begin
        clk = 0;
        forever #5 clk = ~clk; // 10 time units period
    end

    // Test procedure
    initial begin
        // Reset DUT
        rst = 1;
        #10;
        rst = 0;
        #10;

        // Test case for CPOL = 0
        mode = 2'b00; // CPOL = 0, CPHA = 0
        prescaller = 3'b000; // Prescaler value
        lsbfirst = 0; // MSB first
        test_spi_clock_behavior();

        // Test case for CPOL = 1
        mode = 2'b10; // CPOL = 1, CPHA = 0
        prescaller = 3'b000; // Prescaler value
        lsbfirst = 0; // MSB first
        test_spi_clock_behavior();

        // End simulation
        $display("PASS: [REQ_11]");
        $finish;
    end

    // Task to test SPI clock behavior
    task test_spi_clock_behavior;
        integer i;
        reg expected_sck;
        integer prescaler_count;

        // Initialize signals
        wr = 0;
        rd = 0;
        res_senderr = 0;
        miso = 0;

        // Wait for the DUT to stabilize
        #10;

        // Calculate the number of clock cycles based on the prescaler
        prescaler_count = (1 << prescaller) * 2; // 2 for full cycle (high and low)

        // Wait for additional time to ensure DUT is ready
        #10;

        // Check the SPI clock output
        for (i = 0; i < prescaler_count; i++) begin
            @(posedge clk);
            // Check the expected behavior based on mode
            if (mode[1] == 0) begin // CPOL = 0
                expected_sck = (i % 2 == 0) ? 1 : 0; // SCK should toggle
            end else begin // CPOL = 1
                expected_sck = (i % 2 == 0) ? 0 : 1; // SCK should toggle inverted
            end

            // Sample the SCK output after a small delay
            #1; // Small delay to allow DUT to settle
            if (sck !== expected_sck) begin
                $fatal(1, "FAIL: [REQ_11] SCK output mismatch at time %0t: expected %0b, got %0b", $time, expected_sck, sck);
            end
        end
    endtask

endmodule
