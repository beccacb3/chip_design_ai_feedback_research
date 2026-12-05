module tb_REQ_RESET;

    // Parameters
    localparam ADDR_WIDTH = 5;
    localparam DATA_WIDTH = 16;

    // DUT signals
    reg reset;
    reg mdc;
    reg [ADDR_WIDTH-1:0] dev_addr;
    reg [DATA_WIDTH-1:0] reg_din;
    wire [ADDR_WIDTH-1:0] reg_addr;
    wire reg_read;
    wire reg_write;
    wire [DATA_WIDTH-1:0] reg_dout;
    reg mdio; // Changed from tri to reg for driving

    // Instantiate the DUT
    mdio_slave dut (
        .reset(reset),
        .mdc(mdc),
        .mdio(mdio),
        .dev_addr(dev_addr),
        .reg_addr(reg_addr),
        .reg_read(reg_read),
        .reg_write(reg_write),
        .reg_dout(reg_dout),
        .reg_din(reg_din)
    );

    // Clock generation
    initial begin
        mdc = 0;
        forever #5 mdc = ~mdc; // 100MHz clock
    end

    // Test procedure
    initial begin
        // Initialize signals
        reset = 1;
        dev_addr = 5'b00001; // Example device address
        reg_din = 16'h0000; // Example register data

        // Wait for a clock edge
        @(posedge mdc);
        
        // Test reset behavior
        test_reset_active();
        test_reset_active_mdio_high();
        test_reset_active_mdio_low();

        // If all tests pass
        $display("PASS: [REQ_RESET]");
        $finish;
    end

    // Task to check reset behavior
    task test_reset_active();
        // Assert reset
        reset = 1;
        @(posedge mdc);
        
        // Wait for one more clock cycle to ensure DUT has settled
        @(posedge mdc);
        
        // Check internal states after reset
        if (dut.reg_addr !== 5'b0) 
            $fatal(1, "FAIL: [REQ_RESET] reg_addr not cleared on reset");
        if (dut.reg_read !== 1'b0) 
            $fatal(1, "FAIL: [REQ_RESET] reg_read not cleared on reset");
        if (dut.reg_write !== 1'b0) 
            $fatal(1, "FAIL: [REQ_RESET] reg_write not cleared on reset");
        if (dut.reg_dout !== 16'b0) 
            $fatal(1, "FAIL: [REQ_RESET] reg_dout not cleared on reset");
        
        // Deassert reset
        reset = 0;
        @(posedge mdc);
    endtask

    task test_reset_active_mdio_high();
        // Assert reset
        reset = 1;
        @(posedge mdc);
        
        // Drive MDIO high
        mdio = 1'b1;
        @(posedge mdc);
        
        // Wait for one more clock cycle to ensure DUT has settled
        @(posedge mdc);
        
        // Check internal states after reset
        if (dut.reg_addr !== 5'b0) 
            $fatal(1, "FAIL: [REQ_RESET] reg_addr not cleared on reset with mdio high");
        if (dut.reg_read !== 1'b0) 
            $fatal(1, "FAIL: [REQ_RESET] reg_read not cleared on reset with mdio high");
        if (dut.reg_write !== 1'b0) 
            $fatal(1, "FAIL: [REQ_RESET] reg_write not cleared on reset with mdio high");
        if (dut.reg_dout !== 16'b0) 
            $fatal(1, "FAIL: [REQ_RESET] reg_dout not cleared on reset with mdio high");
        
        // Deassert reset
        reset = 0;
        @(posedge mdc);
    endtask

    task test_reset_active_mdio_low();
        // Assert reset
        reset = 1;
        @(posedge mdc);
        
        // Drive MDIO low
        mdio = 1'b0;
        @(posedge mdc);
        
        // Wait for one more clock cycle to ensure DUT has settled
        @(posedge mdc);
        
        // Check internal states after reset
        if (dut.reg_addr !== 5'b0) 
            $fatal(1, "FAIL: [REQ_RESET] reg_addr not cleared on reset with mdio low");
        if (dut.reg_read !== 1'b0) 
            $fatal(1, "FAIL: [REQ_RESET] reg_read not cleared on reset with mdio low");
        if (dut.reg_write !== 1'b0) 
            $fatal(1, "FAIL: [REQ_RESET] reg_write not cleared on reset with mdio low");
        if (dut.reg_dout !== 16'b0) 
            $fatal(1, "FAIL: [REQ_RESET] reg_dout not cleared on reset with mdio low");
        
        // Deassert reset
        reset = 0;
        @(posedge mdc);
    endtask

endmodule
