module tb_REQ_05;

    // Parameters
    localparam WORD_LEN = 8;
    localparam PRESCALLER_SIZE = 3; // 3 bits for prescaler
    localparam CLK_PERIOD = 10; // Clock period for simulation

    // DUT Signals
    reg clk;
    reg rst;
    reg [WORD_LEN-1:0] data; // Changed to reg for inout compatibility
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
        forever #(CLK_PERIOD / 2) clk = ~clk;
    end

    // Test procedure
    initial begin
        // Reset DUT
        rst = 1;
        #CLK_PERIOD;
        rst = 0;
        #CLK_PERIOD;

        // Test scenarios
        test_idle_with_data(0, 0); // mode 0, MSB first
        test_idle_with_data(0, 1); // mode 0, LSB first
        test_idle_with_data(1, 0); // mode 1, MSB first
        test_idle_with_data(1, 1); // mode 1, LSB first
        test_idle_with_data(2, 0); // mode 2, MSB first
        test_idle_with_data(2, 1); // mode 2, LSB first
        test_idle_with_data(3, 0); // mode 3, MSB first
        test_idle_with_data(3, 1); // mode 3, LSB first

        $display("PASS: [REQ_05]");
        $finish;
    end

    // Task to test idle state with data
    task test_idle_with_data(input logic [1:0] mode_input, input logic lsbfirst_input);
        begin
            // Prepare inputs
            mode = mode_input;
            lsbfirst = lsbfirst_input;
            prescaller = 3'b000; // Set prescaler to 0
            data = 8'hA5; // Example data to send
            wr = 1; // Enable write
            res_senderr = 0; // Reset send error flag

            // Wait for a clock cycle
            @(posedge clk);
            wr = 0; // Disable write

            // Wait for another clock cycle to allow DUT to process
            @(posedge clk);

            // Check if the module transitions to busy and asserts slave select
            if (!ss) begin
                $fatal(1, "FAIL: [REQ_05] Slave Select not asserted.");
            end

            // Wait for another clock cycle to ensure shift register is updated
            @(posedge clk);

            // Check if the input buffer is loaded into the shift register
            if (dut.shift_reg_out !== (lsbfirst ? 8'hA5 : 8'h5A)) begin
                $fatal(1, "FAIL: [REQ_05] Shift register not loaded correctly.");
            end

            // Check if the first MOSI bit is set correctly based on mode and bit order
            if (lsbfirst) begin
                if (mode == 2'b00 && mosi !== 1'b1) begin
                    $fatal(1, "FAIL: [REQ_05] Incorrect MOSI bit for mode 0, LSB first.");
                end else if (mode == 2'b01 && mosi !== 1'b1) begin
                    $fatal(1, "FAIL: [REQ_05] Incorrect MOSI bit for mode 1, LSB first.");
                end else if (mode == 2'b10 && mosi !== 1'b0) begin
                    $fatal(1, "FAIL: [REQ_05] Incorrect MOSI bit for mode 2, LSB first.");
                end else if (mode == 2'b11 && mosi !== 1'b0) begin
                    $fatal(1, "FAIL: [REQ_05] Incorrect MOSI bit for mode 3, LSB first.");
                end
            end else begin
                if (mode == 2'b00 && mosi !== 1'b0) begin
                    $fatal(1, "FAIL: [REQ_05] Incorrect MOSI bit for mode 0, MSB first.");
                end else if (mode == 2'b01 && mosi !== 1'b0) begin
                    $fatal(1, "FAIL: [REQ_05] Incorrect MOSI bit for mode 1, MSB first.");
                end else if (mode == 2'b10 && mosi !== 1'b1) begin
                    $fatal(1, "FAIL: [REQ_05] Incorrect MOSI bit for mode 2, MSB first.");
                end else if (mode == 2'b11 && mosi !== 1'b1) begin
                    $fatal(1, "FAIL: [REQ_05] Incorrect MOSI bit for mode 3, MSB first.");
                end
            end
        end
    endtask

endmodule
