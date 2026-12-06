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

    // Internal signal for data
    reg [WORD_LEN-1:0] data_reg;

    // Tri-state buffer for data
    assign data = (wr) ? data_reg : 'bz; // Drive data when writing, high impedance otherwise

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

        // Check initial buffer empty state
        if (buffempty !== expected_buffempty) begin
            $fatal(1, "FAIL: [REQ_02] Initial buffer empty state incorrect.");
        end

        // Write operation
        @(posedge clk);
        wr = 1; // Enable write
        data_reg = expected_data; // Set data to write
        prescaller = 3'b001; // Set prescaler value
        #10; // Wait for a clock cycle

        // Check if buffer empty flag is toggled
        expected_buffempty = 0; // Buffer should not be empty now
        if (buffempty !== expected_buffempty) begin
            $fatal(1, "FAIL: [REQ_02] Buffer empty flag not toggled after write.");
        end

        // Reset write signal
        wr = 0;
        data_reg = 0; // Clear data
        #10; // Wait for a clock cycle

        // Check if buffer is still not empty after write
        if (buffempty !== expected_buffempty) begin
            $fatal(1, "FAIL: [REQ_02] Buffer empty flag incorrect after write.");
        end
    endtask

endmodule
