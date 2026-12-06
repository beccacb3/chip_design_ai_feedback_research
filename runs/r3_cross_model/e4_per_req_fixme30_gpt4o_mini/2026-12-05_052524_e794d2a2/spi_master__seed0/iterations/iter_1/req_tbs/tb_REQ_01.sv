module tb_REQ_01;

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

    // Task to check expected values
    task check_signals(input bit expected_buffempty, input bit expected_senderr, 
                       input bit expected_ss, input bit expected_charreceived);
        if (buffempty !== expected_buffempty) 
            $fatal(1, "FAIL: [REQ_01] buffempty mismatch after reset");
        if (senderr !== expected_senderr) 
            $fatal(1, "FAIL: [REQ_01] senderr mismatch after reset");
        if (ss !== expected_ss) 
            $fatal(1, "FAIL: [REQ_01] ss mismatch after reset");
        if (charreceived !== expected_charreceived) 
            $fatal(1, "FAIL: [REQ_01] charreceived mismatch after reset");
    endtask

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
        data = 0;

        // Reset active
        #10;
        check_signals(1'b1, 1'b0, 1'b1, 1'b0); // Check after reset active

        // Reset released
        rst = 0;
        #10; // Allow time for DUT to process reset

        // Check state after reset is released
        check_signals(1'b1, 1'b0, 1'b1, 1'b0); // Check after reset released

        // End of test
        $display("PASS: [REQ_01]");
        $finish;
    end

endmodule
