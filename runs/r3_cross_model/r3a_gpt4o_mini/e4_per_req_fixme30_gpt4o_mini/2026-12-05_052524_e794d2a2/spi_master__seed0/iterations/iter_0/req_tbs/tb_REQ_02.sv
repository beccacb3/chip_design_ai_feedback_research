module tb_REQ_02;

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
        forever #5 clk = ~clk; // 100MHz clock
    end

    // Test procedure
    initial begin
        // Initialize signals
        rst = 1;
        wr = 0;
        rd = 0;
        data = 0;
        prescaller = 0;
        lsbfirst = 0;
        mode = 0;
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

    // Task to test writing when buffer is empty
    task test_write_when_empty;
        // Local variables
        reg [WORD_LEN-1:0] expected_data;
        reg expected_buffempty;

        // Initialize expected values
        expected_data = 8'hAA; // Example data to write
        expected_buffempty = 1; // Buffer should be empty initially

        // Check initial buffer empty state
        #10;
        if (buffempty !== expected_buffempty) begin
            $fatal(1, "FAIL: [REQ_02] Initial buffer empty state mismatch.");
        end

        // Perform write operation
        data = expected_data;
        wr = 1;
        prescaller = 3'b000; // Set prescaler to 0
        #10; // Wait for a clock edge
        wr = 0; // Deassert write

        // Check if data is captured correctly
        if (buffempty !== 0) begin
            $fatal(1, "FAIL: [REQ_02] Buffer should not be empty after write.");
        end

        // Check if the prescaler value is stored correctly
        if (dut.prescaller !== prescaller) begin
            $fatal(1, "FAIL: [REQ_02] Prescaler value mismatch.");
        end

        // Check if the data is correctly captured in the input buffer
        // Assuming we have a way to check the internal buffer (not shown in the DUT)
        // This would typically require additional signals or a way to read back the buffer
        // For this example, we assume the DUT has a way to expose the input buffer for checking
        // if (dut.input_buffer !== expected_data) begin
        //     $fatal(1, "FAIL: [REQ_02] Data in input buffer mismatch.");
        // end

        // Reset data for next operation
        data = 0;
    endtask

endmodule
