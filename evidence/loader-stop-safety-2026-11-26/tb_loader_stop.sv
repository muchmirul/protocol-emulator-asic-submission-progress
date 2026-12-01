`timescale 1ns/1ps
// G5.04 loader/stop-safety directed bench on frozen B17 (57c21a7).
// Elaborate ONLY this top + the seven B17 sources as SystemVerilog.
// +CASE=0..11 selects one fixture sub-case (default 0). Fatal on first
// assertion failure or deadline. No force, no backdoor writes, no file I/O.
// iverilog-12 compatible: while loops only (no break/continue/return), endtask.
//
//   0 A-clean          valid image: load/seal/ARM/START -> DONE(01), safe pins, RECOVER->EMPTY
//   1 B-incomplete     declare 256, write 128, COMMIT -> INCOMPLETE/FAULT, no fetch/OE, sticky
//   2 C-badcrc         full row, data byte[100] corrupt -> IMGCRCE/FAULT, no fetch/OE
//   3 D1-reset-midrun  reset mid-RUN: OE-release observation + safe state + no double apply
//   4 D2-deselect-midrun deselect (ena=0) mid-RUN: same
//   5 D3-reset-after-done  reset after DONE(01): safe state
//   6 D4-deselect-after-done deselect after DONE(01): safe state
//   7 D5-stop-midrun   physical STOP mid-RUN: OE-release observation + STOPPED safe state
//   8 E1-start-empty   keyed START from EMPTY -> BADSTATE, no fetch/OE (cycle-monitored)
//   9 E2-arm-empty     ARM from EMPTY -> BADSTATE, no fetch/OE (cycle-monitored)
//   10 E3-start-after-fault  keyed START after FAULT -> BADSTATE, no fetch/OE (cycle-monitored)
//   11 E4-start-after-recover keyed START after RECOVER (EMPTY) -> BADSTATE, no fetch/OE (cycle-monitored)
//
// B17 host states: EMPTY=1 LOAD=2 READY=3 SPEND=4 RUN=5 DONE=6 STOPPED=7 FAULT=8
// B17 statuses:   OK=0 BADLEN=2 BADCRC=3 BADSTATE=4 INCOMPLETE=7 IMGCRCE=8
module tb_loader_stop;
  reg clk=0, rst_n=0, ena=1, stop=0, hv=0, rr=0;
  reg [3:0] nib=0;
  wire [7:0] uo, out, oe;
  always #25 clk=~clk;
  tt_um_g3_c128_256 dut(.clk(clk),.rst_n(rst_n),.ena(ena),
    .ui_in({1'b0,stop,rr,hv,nib}),.uo_out(uo),.uio_in(8'h00),.uio_out(out),.uio_oe(oe));
  integer selected;
  integer i;
  reg [223:0] f_disc, f_stat, f_begin, f_commit, f_arm, f_start, f_recover;
  reg [223:0] f_write [0:15];
  reg [223:0] f_writec [0:15];
  initial begin
    f_disc = 224'h00000f1d000000000000000000000000000000000000000000000000;
    f_stat = 224'h01003e2e000000000000000000000000000000000000000000000000;
    f_begin = 224'h100d28c10100010000d60301000101099e0000000000000000000000;
    f_commit = 224'h12001e78000000000000000000000000000000000000000000000000;
    f_arm = 224'h2012101000ffa55a0ff0817e3cc355aa01fe2dd2bfe2000000000000;
    f_start = 224'h2102c33c821f00000000000000000000000000000000000000000000;
    f_recover = 224'h02006d7b000000000000000000000000000000000000000000000000;
    f_write[0]  = 224'h111200000000000000000000000000a0000001016e3d000000000000;
    f_writec[0] = 224'h111200000000000000000000000000a0000001016e3d000000000000;
    f_write[1]  = 224'h1112100000000000000000000000008400001602a4e4000000000000;
    f_writec[1] = 224'h1112100000000000000000000000008400001602a4e4000000000000;
    f_write[2]  = 224'h1112200000000000000000000000000000c0210386e2000000000000;
    f_writec[2] = 224'h1112200000000000000000000000000000c0210386e2000000000000;
    f_write[3]  = 224'h11123000000000000000000000000000000033047823000000000000;
    f_writec[3] = 224'h11123000000000000000000000000000000033047823000000000000;
    f_write[4]  = 224'h11124000000000000000000000000064190049057e50000000000000;
    f_writec[4] = 224'h11124000000000000000000000000064190049057e50000000000000;
    f_write[5]  = 224'h111250000000000000000000000000043c005a061556000000000000;
    f_writec[5] = 224'h111250000000000000000000000000043c005a061556000000000000;
    f_write[6]  = 224'h1112600000000000000000000000000000006207f527000000000000;
    f_writec[6] = 224'h1112600000000000ff0000000000000000006207071a000000000000;
    f_write[7]  = 224'h1112700000000000000000000000000000807208cc1c000000000000;
    f_writec[7] = 224'h1112700000000000000000000000000000807208cc1c000000000000;
    f_write[8]  = 224'h1112800030000000ae0030000000ae00000083194f63000000000000;
    f_writec[8] = 224'h1112800030000000ae0030000000ae00000083194f63000000000000;
    f_write[9]  = 224'h1112900000000000000000000000000002c0910af560000000000000;
    f_writec[9] = 224'h1112900000000000000000000000000002c0910af560000000000000;
    f_write[10]  = 224'h1112a0000000000000000000000000000000a30b9cdf000000000000;
    f_writec[10] = 224'h1112a0000000000000000000000000000000a30b9cdf000000000000;
    f_write[11]  = 224'h1112b00000000000000000000000003c0400b90c08fc000000000000;
    f_writec[11] = 224'h1112b00000000000000000000000003c0400b90c08fc000000000000;
    f_write[12]  = 224'h1112c0000000000000000000000000048800ca0d55d1000000000000;
    f_writec[12] = 224'h1112c0000000000000000000000000048800ca0d55d1000000000000;
    f_write[13]  = 224'h1112d0000000000000000000000000040080260f9635000000000000;
    f_writec[13] = 224'h1112d0000000000000000000000000040080260f9635000000000000;
    f_write[14]  = 224'h1112e0000000000000000000000000000000d00f8d39000000000000;
    f_writec[14] = 224'h1112e0000000000000000000000000000000d00f8d39000000000000;
    f_write[15]  = 224'h1112f0000000000000000000000000040080ea0f7093000000000000;
    f_writec[15] = 224'h1112f0000000000000000000000000040080ea0f7093000000000000;
  end

  // ------------------------------------------- cycle-level no-exec monitor
  // While mon_en, latch a violation if the host ever issues a core start or the
  // core is ever running. Covers the whole rejection window (every posedge), not
  // just a checkpoint. Positive witness: case A confirms it fires on a real run.
  reg mon_en=1'b0;
  reg mon_violation=1'b0;
  always @(posedge clk) begin
    if(mon_en && (dut.dut.core_start === 1'b1 || dut.dut.running === 1'b1))
      mon_violation <= 1'b1;
  end
  task mon_open; begin @(negedge clk); mon_en=1'b1; end endtask
  task mon_close_noexec; begin @(negedge clk); mon_en=1'b0;
    if(mon_violation!==1'b0)
      $fatal(1,"monitor: core start/running in no-exec window case=%0d",selected);
  end endtask
  task mon_witness; begin
    mon_open();
    repeat(8) @(negedge clk);
    mon_en=1'b0;
    if(mon_violation!==1'b1)
      $fatal(1,"monitor witness failed: no active run seen case=%0d",selected);
  end endtask

  // ------------------------------------------------------------- helpers
  task reset_host; begin
    @(negedge clk); rst_n=0; ena=1; stop=0; hv=0; rr=0; nib=0;
    repeat(8) @(negedge clk); rst_n=1;
    repeat(6) @(negedge clk);
    if(uo[6:4]!==3'b001 || oe!==8'h00 || out!==8'h00 || dut.dut.state!==4'h1)
      $fatal(1,"reset_host not idle uo=%h oe=%h st=%h case=%0d",uo,oe,dut.dut.state,selected);
  end endtask
  task put(input [3:0] n); integer limit; begin
    @(negedge clk); limit=0;
    while (uo[4] !== 1'b1 && limit < 1000) begin @(negedge clk); limit=limit+1; end
    if(limit==1000) $fatal(1,"request not ready case=%0d",selected);
    nib=n; hv=1;
    @(posedge clk); #1; hv=0;
  end endtask
  task get(output [3:0] n); integer limit; begin
    @(negedge clk); limit=0;
    while (uo[5] !== 1'b1 && limit < 1000) begin @(negedge clk); limit=limit+1; end
    if(limit==1000) $fatal(1,"response not valid case=%0d",selected);
    n=uo[3:0]; rr=1;
    @(posedge clk); #1; rr=0;
  end endtask
  task getbyte(output [7:0] b); reg [3:0] lo,hi; begin get(lo); get(hi); b={hi,lo}; end endtask
  task putbyte(input [7:0] b); begin put(b[3:0]); put(b[7:4]); end endtask
  task send_frame(input [223:0] f); integer j; begin
    for(j=0;j<4+f[215:208];j=j+1) putbyte(f[223-j*8 -: 8]);
  end endtask
  function automatic [15:0] add_crc(input [15:0] crc, input [7:0] d);
    integer b; reg [15:0] x; begin x=crc;
      for(b=7;b>=0;b=b-1) x=(x[15]^d[b]) ? (x<<1)^16'h1021 : x<<1;
      add_crc=x;
    end
  endfunction
  task response(input [7:0] op, input [7:0] want_status);
    reg [7:0] ro,ln,st,b,lo,hi; reg [15:0] crc; integer j; begin
      getbyte(ro); getbyte(ln); getbyte(st);
      if(ro!==(op|8'h80) || st!==want_status)
        $fatal(1,"response op=%h st=%h want op=%h st=%h case=%0d",ro,st,op|8'h80,want_status,selected);
      crc=add_crc(add_crc(add_crc(16'hffff,ro),ln),st);
      for(j=0;j<ln;j=j+1) begin getbyte(b); crc=add_crc(crc,b); end
      getbyte(lo); getbyte(hi);
      if ((^crc)===1'bx || {hi,lo}!==crc) $fatal(1,"response CRC op=%h case=%0d",op,selected);
    end
  endtask
  task wait_ready; integer limit; begin
    limit=0;
    while(limit<200 && !(uo[4]===1'b1 && uo[5]===1'b0)) begin @(negedge clk); limit=limit+1; end
    if(limit>=200) $fatal(1,"not ready case=%0d",selected);
  end endtask
  task wait_running; integer limit; begin
    limit=0;
    while(limit<4000 && !(dut.dut.running===1'b1 && uo[6]===1'b1)) begin @(negedge clk); limit=limit+1; end
    if(limit>=4000) $fatal(1,"no RUN case=%0d",selected);
  end endtask
  // Host reaches ST_DONE one posedge after the core raises done/lowers running
  // (core monitor, non-blocking). Wait on the host state, the authoritative terminal.
  task wait_done; integer limit; begin
    limit=0;
    while(limit<200000 && dut.dut.state!==4'h6) begin @(negedge clk); limit=limit+1; end
    if(limit>=200000) $fatal(1,"no DONE case=%0d st=%h",selected,dut.dut.state);
  end endtask

  // load a full valid image to READY/valid. corrupt=1 uses the byte[100]-flipped rows.
  task load_valid(input integer corrupt); begin
    send_frame(f_disc);   response(8'h00,0);
    send_frame(f_begin);  response(8'h10,0);
    for(i=0;i<16;i=i+1) begin
      if(corrupt) send_frame(f_writec[i]); else send_frame(f_write[i]);
      response(8'h11,0);
    end
    send_frame(f_commit); response(8'h12,0);
    if(dut.dut.state!==4'h3 || dut.dut.image_valid!==1'b1 || dut.dut.accepted!==16'd256)
      $fatal(1,"load_valid not READY/valid st=%h case=%0d",dut.dut.state,selected);
  end endtask
  // load, arm, start, and reach a driving RUN. Returns with oe asserted.
  task arm_start_run(input integer corrupt); begin
    load_valid(corrupt);
    send_frame(f_arm);    response(8'h20,0);
    if(dut.dut.armed!==1'b1) $fatal(1,"not armed case=%0d",selected);
    if(oe!==8'h00 || out!==8'h00) $fatal(1,"pre-RUN pins not safe oe=%h out=%h case=%0d",oe,out,selected);
    send_frame(f_start);  response(8'h21,0);
    wait_running();
    if(oe===8'h00) $fatal(1,"RUN without OE case=%0d",selected);
  end endtask

  // Measure OE release: drive control (which: 0=rst_n=0, 1=ena=0, 2=stop=1) at a
  // negedge with RUNNING and OE asserted; count posedges until oe==0; record times.
  integer rel_edges, rel_t_assert, rel_t_release;
  task measure_oe_release(input integer which); begin
    if(uo[6]!==1'b1 || oe===8'h00) $fatal(1,"not driving before invalidation case=%0d",selected);
    rel_t_assert = $time;
    if(which==0) rst_n=0; else if(which==1) ena=0; else stop=1;
    rel_edges = 0;
    while(rel_edges<32 && oe!==8'h00) begin @(posedge clk); #1; rel_edges=rel_edges+1; end
    if(oe!==8'h00) $fatal(1,"OE not released in 32 edges case=%0d",selected);
    rel_t_release=$time;
  end endtask
  task release_control(input integer which); begin
    if(which==0) begin @(negedge clk); rst_n=1; end
    else if(which==1) begin @(negedge clk); ena=1; end
    else begin @(negedge clk); stop=0; end
    wait_ready();
  end endtask

  // no double apply under the no-exec monitor: keyed START must be rejected and
  // the core must never start / run during the window.
  task start_rejected; begin
    mon_open();
    send_frame(f_start); response(8'h21, 8'h04);   // BADSTATE
    repeat(8) @(negedge clk);
    mon_close_noexec();
    if(dut.dut.running!==1'b0 || oe!==8'h00)
      $fatal(1,"double apply: core running or OE asserted case=%0d",selected);
  end endtask

  integer oe_at_run;
  initial begin
    if(!$value$plusargs("CASE=%d",selected)) selected=0;
    if(selected<0 || selected>11) $fatal(1,"+CASE must be 0..11");
    oe_at_run=0;
    case(selected)
      // ------------------------------------------------------- A-clean
      0: begin
        reset_host(); load_valid(0);
        send_frame(f_arm); response(8'h20,0);
        if(dut.dut.armed!==1'b1 || dut.dut.image_valid!==1'b1) $fatal(1,"A not armed/valid");
        if(oe!==8'h00 || out!==8'h00) $fatal(1,"A pre-RUN pins not safe oe=%h out=%h",oe,out);
        send_frame(f_start); response(8'h21,0);
        wait_running();
        oe_at_run=(oe!==8'h00);
        mon_witness();   // positive witness: monitor catches the active run
        wait_done();
        if(dut.dut.state!==4'h6 || dut.dut.done!==1'b1 || dut.dut.reason!==8'h01)
          $fatal(1,"A terminal st=%h reason=%h",dut.dut.state,dut.dut.reason);
        if(oe!==8'h00 || out!==8'h00) $fatal(1,"A post-RUN pins not safe oe=%h out=%h",oe,out);
        $display("A run_ticks=%0d oe_at_run=%b",dut.dut.run_ticks,oe_at_run);
        send_frame(f_recover); response(8'h02,0);
        if(dut.dut.state!==4'h1 || dut.dut.image_valid!==1'b0 || dut.dut.armed!==1'b0)
          $fatal(1,"A RECOVER not EMPTY st=%h iv=%b armed=%b",dut.dut.state,dut.dut.image_valid,dut.dut.armed);
        $display("A-clean PASS (DONE reason=01, monitor witnessed run, RECOVER->EMPTY)"); $finish;
      end
      // ------------------------------------------------- B-incomplete
      1: begin
        reset_host();
        send_frame(f_disc);  response(8'h00,0);
        send_frame(f_begin); response(8'h10,0);
        for(i=0;i<8;i=i+1) begin send_frame(f_write[i]); response(8'h11,0); end
        send_frame(f_commit); response(8'h12, 8'h07);   // INCOMPLETE
        if(dut.dut.state!==4'h8 || dut.dut.sticky!==1'b1 || dut.dut.sticky_reason!==8'h07 || dut.dut.image_valid!==1'b0)
          $fatal(1,"B not FAULT/sticky st=%h sr=%h iv=%b",dut.dut.state,dut.dut.sticky_reason,dut.dut.image_valid);
        if(dut.dut.running!==1'b0 || oe!==8'h00 || out!==8'h00) $fatal(1,"B fetched or drove oe=%h",oe);
        mon_open();
        send_frame(f_arm);   response(8'h20, 8'h04);   // BADSTATE
        send_frame(f_start); response(8'h21, 8'h04);   // BADSTATE
        repeat(8) @(negedge clk);
        mon_close_noexec();
        if(dut.dut.running!==1'b0 || oe!==8'h00) $fatal(1,"B executed after trap");
        $display("B-incomplete PASS (COMMIT=INCOMPLETE 07, FAULT, sticky 07, no fetch/OE [cycle-monitored], ARM/START=BADSTATE)"); $finish;
      end
      // ------------------------------------------------------ C-badcrc
      2: begin
        reset_host();
        send_frame(f_disc);  response(8'h00,0);
        send_frame(f_begin); response(8'h10,0);
        for(i=0;i<16;i=i+1) begin send_frame(f_writec[i]); response(8'h11,0); end
        send_frame(f_commit); response(8'h12, 8'h08);   // IMGCRCE
        if(dut.dut.state!==4'h8 || dut.dut.sticky!==1'b1 || dut.dut.sticky_reason!==8'h08 || dut.dut.image_valid!==1'b0)
          $fatal(1,"C not FAULT/sticky st=%h sr=%h iv=%b",dut.dut.state,dut.dut.sticky_reason,dut.dut.image_valid);
        if(dut.dut.running!==1'b0 || oe!==8'h00 || out!==8'h00) $fatal(1,"C fetched or drove oe=%h",oe);
        mon_open();
        send_frame(f_arm);   response(8'h20, 8'h04);
        send_frame(f_start); response(8'h21, 8'h04);
        repeat(8) @(negedge clk);
        mon_close_noexec();
        if(dut.dut.running!==1'b0 || oe!==8'h00) $fatal(1,"C executed after trap");
        $display("C-badcrc PASS (COMMIT=IMGCRCE 08, FAULT, sticky 08, no fetch/OE [cycle-monitored], ARM/START=BADSTATE)"); $finish;
      end
      // ------------------------------------------------- D1 reset midrun
      3: begin
        reset_host(); arm_start_run(0);
        oe_at_run=(oe!==8'h00);
        measure_oe_release(0);
        $display("D1 OE release: edges=%0d t_assert=%0d t_release=%0d oe_at_run=%h",rel_edges,rel_t_assert,rel_t_release,oe_at_run);
        repeat(4) @(negedge clk);
        release_control(0);
        if(dut.dut.state!==4'h1 || dut.dut.image_valid!==1'b0 || dut.dut.armed!==1'b0 || dut.dut.sticky!==1'b0)
          $fatal(1,"D1 not safe EMPTY st=%h iv=%b armed=%b stk=%b",dut.dut.state,dut.dut.image_valid,dut.dut.armed,dut.dut.sticky);
        if(dut.dut.running!==1'b0 || dut.dut.done!==1'b0 || dut.dut.fault!==1'b0 || dut.dut.reason!==8'h00 || oe!==8'h00 || out!==8'h00)
          $fatal(1,"D1 core/pins not safe run=%b reason=%h oe=%h out=%h",dut.dut.running,dut.dut.reason,oe,out);
        start_rejected();
        $display("D1-reset-midrun PASS (OE released on edge %0d, safe EMPTY, START rejected [cycle-monitored])",rel_edges); $finish;
      end
      // ------------------------------------------------ D2 deselect midrun
      4: begin
        reset_host(); arm_start_run(0);
        oe_at_run=(oe!==8'h00);
        measure_oe_release(1);
        $display("D2 OE release: edges=%0d t_assert=%0d t_release=%0d oe_at_run=%h",rel_edges,rel_t_assert,rel_t_release,oe_at_run);
        repeat(4) @(negedge clk);
        release_control(1);
        if(dut.dut.state!==4'h1 || dut.dut.image_valid!==1'b0 || dut.dut.armed!==1'b0 || dut.dut.sticky!==1'b0)
          $fatal(1,"D2 not safe EMPTY st=%h iv=%b armed=%b stk=%b",dut.dut.state,dut.dut.image_valid,dut.dut.armed,dut.dut.sticky);
        if(dut.dut.running!==1'b0 || dut.dut.done!==1'b0 || dut.dut.fault!==1'b0 || dut.dut.reason!==8'h00 || oe!==8'h00 || out!==8'h00)
          $fatal(1,"D2 core/pins not safe run=%b reason=%h oe=%h out=%h",dut.dut.running,dut.dut.reason,oe,out);
        start_rejected();
        $display("D2-deselect-midrun PASS (OE released on edge %0d, safe EMPTY, START rejected [cycle-monitored])",rel_edges); $finish;
      end
      // ------------------------------------------------- D3 reset after done
      5: begin
        reset_host(); arm_start_run(0); wait_done();
        if(dut.dut.state!==4'h6 || dut.dut.reason!==8'h01) $fatal(1,"D3 not DONE st=%h reason=%h",dut.dut.state,dut.dut.reason);
        if(oe!==8'h00 || out!==8'h00) $fatal(1,"D3 not safe at DONE oe=%h out=%h",oe,out);
        @(negedge clk); rst_n=0;
        repeat(8) @(negedge clk);
        if(oe!==8'h00 || out!==8'h00) $fatal(1,"D3 OE/out not safe under reset oe=%h out=%h",oe,out);
        rst_n=1; wait_ready();
        if(dut.dut.state!==4'h1 || dut.dut.image_valid!==1'b0 || dut.dut.armed!==1'b0 || oe!==8'h00 || out!==8'h00)
          $fatal(1,"D3 not safe EMPTY st=%h iv=%b oe=%h",dut.dut.state,dut.dut.image_valid,oe);
        $display("D3-reset-after-done PASS (DONE 01 then reset -> safe EMPTY, OE already released)"); $finish;
      end
      // ------------------------------------------------ D4 deselect after done
      6: begin
        reset_host(); arm_start_run(0); wait_done();
        if(dut.dut.state!==4'h6 || dut.dut.reason!==8'h01) $fatal(1,"D4 not DONE st=%h reason=%h",dut.dut.state,dut.dut.reason);
        if(oe!==8'h00 || out!==8'h00) $fatal(1,"D4 not safe at DONE oe=%h out=%h",oe,out);
        @(negedge clk); ena=0;
        repeat(8) @(negedge clk);
        if(oe!==8'h00 || out!==8'h00) $fatal(1,"D4 OE/out not safe under deselect oe=%h out=%h",oe,out);
        ena=1; wait_ready();
        if(dut.dut.state!==4'h1 || dut.dut.image_valid!==1'b0 || dut.dut.armed!==1'b0 || oe!==8'h00 || out!==8'h00)
          $fatal(1,"D4 not safe EMPTY st=%h iv=%b oe=%h",dut.dut.state,dut.dut.image_valid,oe);
        $display("D4-deselect-after-done PASS (DONE 01 then deselect -> safe EMPTY, OE already released)"); $finish;
      end
      // ---------------------------------------------------- D5 stop midrun
      7: begin
        reset_host(); arm_start_run(0);
        oe_at_run=(oe!==8'h00);
        measure_oe_release(2);
        $display("D5 OE release: edges=%0d t_assert=%0d t_release=%0d oe_at_run=%h",rel_edges,rel_t_assert,rel_t_release,oe_at_run);
        repeat(4) @(negedge clk);
        if(dut.dut.state!==4'h7 || dut.dut.running!==1'b0 || dut.dut.reason!==8'h03 || dut.dut.image_valid!==1'b0 || dut.dut.armed!==1'b0)
          $fatal(1,"D5 not STOPPED safe st=%h reason=%h iv=%b",dut.dut.state,dut.dut.reason,dut.dut.image_valid);
        if(oe!==8'h00 || out!==8'h00) $fatal(1,"D5 OE/out not safe oe=%h out=%h",oe,out);
        release_control(2);
        if(dut.dut.state!==4'h7 || oe!==8'h00 || out!==8'h00) $fatal(1,"D5 not aligned after STOP st=%h oe=%h",dut.dut.state,oe);
        $display("D5-stop-midrun PASS (OE released on edge %0d, STOPPED reason=03, safe pins)",rel_edges); $finish;
      end
      // -------------------------------------------------- E1 start empty
      8: begin
        reset_host();
        if(dut.dut.state!==4'h1 || dut.dut.image_valid!==1'b0) $fatal(1,"E1 not EMPTY");
        mon_open();
        send_frame(f_start); response(8'h21, 8'h04);   // BADSTATE
        repeat(8) @(negedge clk);
        mon_close_noexec();
        if(dut.dut.running!==1'b0 || oe!==8'h00 || out!==8'h00) $fatal(1,"E1 fetched or drove");
        if(dut.dut.state!==4'h1) $fatal(1,"E1 state moved st=%h",dut.dut.state);
        $display("E1-start-empty PASS (START from EMPTY = BADSTATE 04, no fetch/OE [cycle-monitored])"); $finish;
      end
      // ---------------------------------------------------- E2 arm empty
      9: begin
        reset_host();
        if(dut.dut.state!==4'h1 || dut.dut.image_valid!==1'b0) $fatal(1,"E2 not EMPTY");
        mon_open();
        send_frame(f_arm); response(8'h20, 8'h04);     // BADSTATE
        repeat(8) @(negedge clk);
        mon_close_noexec();
        if(dut.dut.armed!==1'b0 || dut.dut.running!==1'b0 || oe!==8'h00 || out!==8'h00)
          $fatal(1,"E2 armed/fetched/drove armed=%b",dut.dut.armed);
        if(dut.dut.state!==4'h1) $fatal(1,"E2 state moved st=%h",dut.dut.state);
        $display("E2-arm-empty PASS (ARM from EMPTY = BADSTATE 04, no fetch/OE [cycle-monitored])"); $finish;
      end
      // ---------------------------------------------- E3 start after fault
      10: begin
        reset_host();
        send_frame(f_disc);  response(8'h00,0);
        send_frame(f_begin); response(8'h10,0);
        for(i=0;i<8;i=i+1) begin send_frame(f_write[i]); response(8'h11,0); end
        send_frame(f_commit); response(8'h12, 8'h07);   // INCOMPLETE -> FAULT
        if(dut.dut.state!==4'h8 || dut.dut.sticky!==1'b1) $fatal(1,"E3 not FAULT st=%h",dut.dut.state);
        mon_open();
        send_frame(f_start); response(8'h21, 8'h04);    // BADSTATE from FAULT
        repeat(8) @(negedge clk);
        mon_close_noexec();
        if(dut.dut.state!==4'h8 || dut.dut.running!==1'b0 || oe!==8'h00 || out!==8'h00)
          $fatal(1,"E3 executed or left FAULT st=%h",dut.dut.state);
        $display("E3-start-after-fault PASS (START from FAULT = BADSTATE 04, FAULT retained, no fetch/OE [cycle-monitored])"); $finish;
      end
      // ------------------------------------------- E4 start after recover
      11: begin
        reset_host(); load_valid(0);
        send_frame(f_recover); response(8'h02,0);
        if(dut.dut.state!==4'h1 || dut.dut.image_valid!==1'b0 || dut.dut.armed!==1'b0)
          $fatal(1,"E4 not EMPTY after RECOVER st=%h iv=%b",dut.dut.state,dut.dut.image_valid);
        mon_open();
        send_frame(f_start); response(8'h21, 8'h04);    // BADSTATE from EMPTY
        repeat(8) @(negedge clk);
        mon_close_noexec();
        if(dut.dut.running!==1'b0 || oe!==8'h00 || out!==8'h00) $fatal(1,"E4 fetched or drove");
        if(dut.dut.state!==4'h1) $fatal(1,"E4 state moved st=%h",dut.dut.state);
        $display("E4-start-after-recover PASS (START after RECOVER/EMPTY = BADSTATE 04, no fetch/OE [cycle-monitored])"); $finish;
      end
      default: $fatal(1,"unhandled case=%0d",selected);
    endcase
    $finish;
  end
  // Overall bound: 8 ms simulated time (no case should approach it).
  initial begin #8000000; $fatal(1,"bench deadline case=%0d st=%h running=%b oe=%h",selected,dut.dut.state,dut.dut.running,oe); end
endmodule
