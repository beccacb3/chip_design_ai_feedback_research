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
        forever #5 clk = ~clk; // 100MHz clock
    end

    // Task to check output signals
    task check_outputs;
        bit expected_buffempty;
        bit expected_senderr;
        bit expected_ss;
        bit expected_charreceived;
        
        begin
            if (buffempty !== expected_buffempty) 
                $fatal(1, "FAIL: [REQ_01] buffempty should be %b after reset", expected_buffempty);
            if (senderr !== expected_senderr) 
                $fatal(1, "FAIL: [REQ_01] senderr should be %b after reset", expected_senderr);
            if (ss !== expected_ss) 
                $fatal(1, "FAIL: [REQ_01] ss should be %b after reset", expected_ss);
            if (charreceived !== expected_charreceived) 
                $fatal(1, "FAIL: [REQ_01] charreceived should be %b after reset", expected_charreceived);
        end
    endtask

    // Test procedure
    initial begin
        // Initialize signals
        rst = 1;
        data = 0;
        wr = 0;
        rd = 0;
        prescaller = 0;
        lsbfirst = 0;
        mode = 0;
        res_senderr = 0;
        miso = 0;

        // Reset active
        #10;
        check_outputs(1'b1, 1'b0, 1'b0, 1'b0); // Check expected values during reset

        // Reset released
        rst = 0;
        #20; // Allow time for DUT to process reset

        // Check state after reset is released
        check_outputs(1'b1, 1'b0, 1'b1, 1'b0); // Check expected values after reset released

        // Reset send error flag
        res_senderr = 1;
        #10; // Allow time for DUT to process reset of senderr
        res_senderr = 0; // Release reset

        // Check senderr after reset
        if (senderr !== 1'b0) 
            $fatal(1, "FAIL: [REQ_01] senderr should be low after res_senderr reset");

        // End of test
        $display("PASS: [REQ_01]");
        $finish;
    end

endmodule
