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
        forever #5 clk = ~clk; // 100MHz clock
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

    // Task to test writing when buffer is empty
    task test_write_when_empty;
        // Local variables
        reg [WORD_LEN-1:0] expected_data;
        reg expected_buffempty;

        // Initialize expected values
        expected_data = 8'hAA; // Example data to write
        expected_buffempty = 1; // Initially, buffer should be empty

        // Write operation
        @(posedge clk);
        wr = 1; // Enable write
        data = expected_data; // Set data to write
        prescaller = 3'b001; // Set prescaler value
        #10; // Wait for a clock cycle

        // Check if data is captured correctly
        if (dut.input_buffer !== expected_data) begin
            $fatal(1, "FAIL: [REQ_02] Data not captured correctly in input buffer.");
        end

        // Check if buffer empty flag is toggled
        if (buffempty !== expected_buffempty) begin
            $fatal(1, "FAIL: [REQ_02] Buffer empty flag not toggled after write.");
        end

        // Check if prescaler value is stored correctly
        if (dut.prescallerbuff !== prescaller) begin
            $fatal(1, "FAIL: [REQ_02] Prescaler value not stored correctly.");
        end

        // Reset write signal
        wr = 0;
        data = 0; // Clear data
        #10; // Wait for a clock cycle

        // Check if buffer is no longer empty after write
        expected_buffempty = 0; // Buffer should not be empty now
        if (buffempty !== expected_buffempty) begin
            $fatal(1, "FAIL: [REQ_02] Buffer empty flag incorrect after write.");
        end
    endtask

endmodule
