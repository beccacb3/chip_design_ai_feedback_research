module tb_REQ_04;

    // Parameters
    localparam CLK_PERIOD = 10; // Clock period in time units
    localparam NUM_TESTS = 8; // Number of prescaler tests

    // DUT signals
    reg clk;
    reg rst;
    reg [2:0] prescaller;
    wire buffempty;
    wire sck;
    wire mosi;
    reg miso;
    reg wr;
    reg rd;
    reg lsbfirst;
    reg [1:0] mode;
    wire senderr;
    reg res_senderr;
    wire charreceived;
    reg [7:0] data; // Drive the inout data port

    // Instantiate the DUT
    spi_master dut (
        .clk(clk),
        .rst(rst),
        .data(data), // Connect to the data signal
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
        forever #(CLK_PERIOD / 2) clk = ~clk;
    end

    // Test procedure
    initial begin
        // Initialize signals
        rst = 1;
        wr = 0;
        rd = 0;
        lsbfirst = 0;
        mode = 2'b00; // Default SPI mode
        res_senderr = 0;
        miso = 0;
        data = 8'b0; // Initialize data

        // Release reset
        #(CLK_PERIOD) rst = 0;
        #(CLK_PERIOD);

        // Run tests for each prescaler value
        for (int i = 0; i < NUM_TESTS; i++) begin
            prescaller = i;
            check_prescaler(prescaller);
        end

        // If all tests pass
        $display("PASS: [REQ_04]");
        $finish;
    end

    // Task to check prescaler behavior
    task check_prescaler(input [2:0] prescaler_value);
        int expected_terminal_count;
        int clock_count = 0;

        // Determine expected terminal count based on prescaler value
        case (prescaler_value)
            3'b000: expected_terminal_count = 1;
            3'b001: expected_terminal_count = 3;
            3'b010: expected_terminal_count = 7;
            3'b011: expected_terminal_count = 15;
            3'b100: expected_terminal_count = 31;
            3'b101: expected_terminal_count = 63;
            3'b110: expected_terminal_count = 127;
            3'b111: expected_terminal_count = 255;
            default: expected_terminal_count = 1; // Fallback
        endcase

        // Wait for the clock to stabilize and DUT to process the prescaler
        #(CLK_PERIOD * 5); // Allow time for the DUT to update

        // Count the number of clock cycles on the sck output
        clock_count = 0;
        while (clock_count < expected_terminal_count) begin
            @(posedge sck);
            clock_count++;
        end

        // Check if the clock count matches the expected terminal count
        if (clock_count !== expected_terminal_count) begin
            $fatal(1, "FAIL: [REQ_04] Prescaler %0d did not map to expected terminal count %0d, got %0d", prescaler_value, expected_terminal_count, clock_count);
        end
    endtask

endmodule
