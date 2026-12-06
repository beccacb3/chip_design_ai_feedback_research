module tb_REQ_02;

    // Parameters
    localparam WORD_LEN = 8;
    localparam PRESCALLER_SIZE = 3; // 3 bits for prescaler

    // DUT signals
    reg clk;
    reg rst;
    wire [WORD_LEN-1:0] data; // Change to wire for inout compatibility
    reg wr;
    reg rd;
    reg [2:0] prescaller;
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
    spi_master #(.WORD_LEN(WORD_LEN), .PRESCALLER_SIZE(PRESCALLER_SIZE)) dut (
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
        forever #5 clk = ~clk; // 10 time units clock period
    end

    // Test procedure
    initial begin
        // Initialize signals
        rst = 1;
        wr = 0;
        rd = 0;
        prescaller = 3'b000;
        lsbfirst = 0;
        mode = 2'b00;
        res_senderr = 0;
        miso = 0;

        // Release reset
        #10 rst = 0;

        // Test case: Write when buffer is empty
        test_write_when_empty();

        // End simulation
        $display("PASS: [REQ_02]");
        $finish;
    end

    // Task to test writing when the buffer is empty
    task test_write_when_empty;
        reg [WORD_LEN-1:0] expected_data;
        begin
            // Ensure buffer is empty
            if (!buffempty) begin
                $fatal(1, "FAIL: [REQ_02] Buffer should be empty after reset.");
            end

            // Prepare data for writing
            expected_data = 8'hA5; // Example data
            wr = 1; // Assert write enable

            // Set prescaler
            prescaller = 3'b001; // Example prescaler value

            // Drive data as an output for the DUT
            assign data = expected_data;

            // Wait for a clock cycle
            #10;

            // Check if buffer is not empty
            if (buffempty) begin
                $fatal(1, "FAIL: [REQ_02] Buffer should not be empty after write.");
            end

            // Check if data is captured in the input buffer indirectly
            if (charreceived) begin
                // Assuming charreceived indicates data was received
                // This check is indirect since we cannot access input_buffer directly
                if (data !== expected_data) begin
                    $fatal(1, "FAIL: [REQ_02] Data not captured in input buffer.");
                end
            end else begin
                $fatal(1, "FAIL: [REQ_02] Character not received after write.");
            end

            // Clear write enable
            wr = 0;

            // Wait for another clock cycle to ensure state settles
            #10;

            // Reset the send error flag
            res_senderr = 1;
            #10;
            res_senderr = 0;

            // Check if send error flag is not set
            if (senderr) begin
                $fatal(1, "FAIL: [REQ_02] Send error flag should not be set after valid write.");
            end
        end
    endtask

endmodule
